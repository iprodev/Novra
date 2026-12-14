// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import android.content.Context
import android.util.Log
import app.iprodev.novra.engine.mobile.Service
import app.iprodev.novra.engine.mobile.Web
import java.nio.ByteBuffer
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import org.chromium.net.CronetEngine
import org.chromium.net.CronetException
import org.chromium.net.CronetProvider
import org.chromium.net.ExperimentalCronetEngine
import org.chromium.net.UploadDataProviders
import org.chromium.net.UrlRequest
import org.chromium.net.UrlResponseInfo
import org.json.JSONObject

/**
 * Chrome's network stack (Cronet, built into the app) for the engine's
 * XHTTP ways that need nothing a browser would not do: their requests are
 * Chrome's in every byte, its TLS handshake, its HTTP/2 and its headers,
 * not an imitation of them. The engine starts each request; what comes
 * back goes to it as it is read, so a body comes no faster than the engine
 * takes it.
 */
class Chrome private constructor(
    private val context: Context,
    private val service: Service,
    private val version: String,
) : Web {
    private val executor = Executors.newCachedThreadPool()
    private val requests = ConcurrentHashMap<Long, UrlRequest>()
    private val canceled = ConcurrentHashMap.newKeySet<Long>()

    /** Open once the stack is loaded, or known not to load (failed). */
    private val ready = CountDownLatch(1)
    @Volatile
    private var failed: Throwable? = null

    /** The names to connect to elsewhere, each to its address: a CDN's name to the CDN's address in the link. */
    private val map = LinkedHashMap<String, String>()
    private var engine: CronetEngine? = null

    /**
     * The origins (name and port) asked for over HTTP/3, and the engine
     * for them: QUIC on, with a hint for each, as Chrome has for a site it
     * knows offers HTTP/3. It races TCP, which carries on where UDP does
     * not get through. The other engine has QUIC off: a CDN that offers
     * HTTP/3 does not take a way over TCP onto UDP.
     */
    private val quic = LinkedHashSet<Pair<String, Int>>()
    private var engineH3: CronetEngine? = null

    /** What Chrome on a phone calls itself (its reduced form), for this Chrome. */
    private val userAgent =
        "Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/${version.substringBefore('.')}.0.0.0 Mobile Safari/537.36"

    /** The languages a browser here asks for. */
    private val languages: String = Locale.getDefault().let { locale ->
        val tag = locale.toLanguageTag()
        if (locale.language.isEmpty() || locale.language == "en") "en-US,en;q=0.9" else "$tag,${locale.language};q=0.9,en-US;q=0.8,en;q=0.7"
    }

    /**
     * The engine for requests to host:port connecting to address, over
     * HTTP/3 if http3: built anew when a name is to go somewhere new, or
     * a new origin is asked for over HTTP/3.
     */
    @Synchronized
    private fun engineFor(host: String, port: Int, address: String, http3: Boolean): CronetEngine {
        val to = address.substringBeforeLast(':').removePrefix("[").removeSuffix("]")
        if (to.isNotEmpty() && to != host.removePrefix("[").removeSuffix("]") && map[host] != to) {
            map[host] = to
            // The ones before are left to their requests: they end with
            // them.
            engine = null
            engineH3 = null
        }
        if (!http3) return engine ?: build(context, userAgent, map, null).also { engine = it }
        if (quic.add(host to port)) engineH3 = null
        return engineH3 ?: build(context, userAgent, map, quic).also { engineH3 = it }
    }

    // No body comes as null (a nil slice of Go's).
    override fun request(id: Long, method: String, url: String, address: String, headers: String, body: ByteArray?, http3: Boolean) {
        // Started once the stack is loaded: the engine may ask before.
        executor.execute {
            ready.await()
            val why = failed
            if (why != null) {
                service.webEnd(id, "Chrome's network stack cannot be used: $why")
                return@execute
            }
            if (canceled.remove(id)) return@execute
            try {
                start(id, method, url, address, headers, body, http3)
            } catch (e: Exception) {
                Log.w(TAG, "a request could not be made", e)
                service.webEnd(id, e.toString())
            }
        }
    }

    private fun start(id: Long, method: String, url: String, address: String, headers: String, body: ByteArray?, http3: Boolean) {
        val uri = android.net.Uri.parse(url)
        val host = uri.host ?: throw Exception("no host in the request")
        val port = if (uri.port > 0) uri.port else if (uri.scheme == "http") 80 else 443
        // Each said to the builder on its own: what its calls answer is
        // not leant on.
        val builder = engineFor(host, port, address, http3).newUrlRequestBuilder(url, Callback(id), executor)
        builder.setHttpMethod(method)
        builder.disableCache()
        builder.addHeader("Accept-Language", languages)
        for (line in headers.split('\n')) {
            val colon = line.indexOf(':')
            if (colon <= 0) continue
            val name = line.substring(0, colon).trim()
            // The stack says these itself, as Chrome does.
            if (name.equals("Host", true) || name.equals("User-Agent", true) || name.equals("Content-Length", true)) continue
            builder.addHeader(name, line.substring(colon + 1).trim())
        }
        if (body != null && body.isNotEmpty()) builder.setUploadDataProvider(UploadDataProviders.create(body), executor)
        val request = builder.build()
        requests[id] = request
        request.start()
    }

    override fun cancel(id: Long) {
        val request = requests.remove(id)
        if (request != null) request.cancel() else canceled.add(id)
    }

    private inner class Callback(private val id: Long) : UrlRequest.Callback() {
        override fun onRedirectReceived(request: UrlRequest, info: UrlResponseInfo, newLocationUrl: String) {
            request.followRedirect()
        }

        override fun onResponseStarted(request: UrlRequest, info: UrlResponseInfo) {
            val lines = StringBuilder()
            for ((name, value) in info.allHeadersAsList) lines.append(name).append(": ").append(value).append('\n')
            service.webResponse(id, info.httpStatusCode.toLong(), lines.toString())
            request.read(ByteBuffer.allocateDirect(READ))
        }

        override fun onReadCompleted(request: UrlRequest, info: UrlResponseInfo, buffer: ByteBuffer) {
            buffer.flip()
            if (buffer.hasRemaining()) {
                val data = ByteArray(buffer.remaining())
                buffer.get(data)
                // Returns once the engine has it.
                service.webData(id, data)
            }
            buffer.clear()
            request.read(buffer)
        }

        override fun onSucceeded(request: UrlRequest, info: UrlResponseInfo) {
            requests.remove(id)
            service.webEnd(id, "")
        }

        override fun onFailed(request: UrlRequest, info: UrlResponseInfo?, error: CronetException) {
            requests.remove(id)
            service.webEnd(id, error.message ?: "the request failed")
        }

        override fun onCanceled(request: UrlRequest, info: UrlResponseInfo?) {
            requests.remove(id)
            service.webEnd(id, "canceled")
        }
    }

    companion object {
        private const val TAG = "Novra"
        private const val READ = 32 * 1024

        /**
         * Gives the engine Chrome's network stack: the one built into the
         * app, never a stand-in that is not Chrome's. It is loaded off the
         * main thread, the engine's first requests waiting for it; where
         * it cannot be had, it is taken back, and the ways make their own.
         */
        fun give(context: Context, service: Service) {
            val packaged = try {
                CronetProvider.getAllProviders(context)
                    .firstOrNull { it.name == CronetProvider.PROVIDER_NAME_APP_PACKAGED && it.isEnabled }
            } catch (e: Throwable) {
                null
            }
            if (packaged == null) {
                Log.w(TAG, "the app's own Chrome network stack is not there; the ways make their own requests")
                return
            }
            val chrome = Chrome(context.applicationContext, service, packaged.version)
            service.setWeb(chrome)
            Thread {
                try {
                    chrome.engineFor("", 443, "", false)
                    Log.i(TAG, "Chrome's network stack ${packaged.version} for the ways that can use it")
                } catch (e: Throwable) {
                    chrome.failed = e
                    service.setWeb(null)
                    Log.w(TAG, "Chrome's network stack cannot be used; the ways make their own requests: $e")
                } finally {
                    chrome.ready.countDown()
                }
            }.start()
        }

        private fun build(context: Context, userAgent: String, map: Map<String, String>, quic: Set<Pair<String, Int>>?): CronetEngine {
            val builder = ExperimentalCronetEngine.Builder(context)
            builder.enableHttp2(true)
            // QUIC only where asked for: it is over UDP, which networks
            // that filter often slow.
            builder.enableQuic(quic != null)
            for ((host, port) in quic ?: emptySet()) builder.addQuicHint(host.removePrefix("[").removeSuffix("]"), port, port)
            builder.enableBrotli(true)
            builder.setUserAgent(userAgent)
            if (map.isNotEmpty()) {
                val rules = map.entries.joinToString(",") { (name, to) -> "MAP $name ${if (to.contains(':')) "[$to]" else to}" }
                builder.setExperimentalOptions(JSONObject().put("HostResolverRules", JSONObject().put("host_resolver_rules", rules)).toString())
            }
            return builder.build()
        }
    }
}

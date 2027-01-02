// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import android.annotation.SuppressLint
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.util.Log
import android.webkit.RenderProcessGoneDetail
import android.webkit.WebMessage
import android.webkit.WebMessagePort
import android.webkit.WebView
import android.webkit.WebViewClient
import app.iprodev.novra.engine.mobile.Mobile
import app.iprodev.novra.engine.mobile.Service
import app.iprodev.novra.engine.mobile.WebRTC

/**
 * The WebView's WebRTC, for the engine's WebRTC ways: each data channel is
 * opened by the browser's own RTCPeerConnection, in a page the engine
 * gives (Mobile.webRTCPage), so that every packet is Chrome's, its ICE,
 * its DTLS and its SCTP. The app only passes messages between the engine
 * and the page: the WebView is not shown, and nothing it loads comes from
 * the network.
 */
class Rtc private constructor(private val app: Context, private val service: Service) : WebRTC {
    private val main = Handler(Looper.getMainLooper())

    /** Where the page's messages are given to the engine, which may wait to take them: not the main thread. */
    private val told = HandlerThread("novra-webrtc").apply { start() }

    // The main thread's alone.
    private var view: WebView? = null
    private var port: WebMessagePort? = null
    /** What the engine posted before the page was ready, in order. */
    private val waiting = ArrayList<String>()

    override fun post(message: String) {
        main.post {
            val p = port
            if (p == null) waiting.add(message) else p.postMessage(WebMessage(message))
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun load() {
        val v = WebView(app)
        v.settings.javaScriptEnabled = true
        v.webViewClient = object : WebViewClient() {
            /**
             * A WebView of before Chrome 56 has no WebRTC for the page, and
             * may not read its script: Android 7's own, if nobody updated it.
             */
            override fun onPageFinished(view: WebView, url: String?) {
                view.evaluateJavascript("typeof novraRTC + typeof RTCPeerConnection") { kinds ->
                    if (port != null || view !== this@Rtc.view) return@evaluateJavascript
                    if (kinds == "\"functionfunction\"") speak(view) else main.post { giveUp("the WebView has no WebRTC") }
                }
            }

            /** The renderer ended: its channels with it. A new one is loaded; the app goes on. */
            override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
                Log.w(TAG, "the WebView's renderer ended; its WebRTC channels end, and it is loaded again")
                if (view === this@Rtc.view) {
                    this@Rtc.view = null
                    port = null
                    service.webRTCGone()
                    main.postDelayed({ start() }, 1000)
                }
                view.destroy()
                return true
            }
        }
        // Timers and the page go on while no screen shows it.
        v.resumeTimers()
        v.onResume()
        view = v
        v.loadDataWithBaseURL(BASE, Mobile.webRTCPage(), "text/html", "utf-8", null)
    }

    /** Hands the page its port, and what the engine posted before. */
    private fun speak(view: WebView) {
        val ports = view.createWebMessageChannel()
        ports[0].setWebMessageCallback(object : WebMessagePort.WebMessageCallback() {
            override fun onMessage(p: WebMessagePort, message: WebMessage) {
                val data = message.data ?: return
                try {
                    service.webRTCTold(data)
                } catch (e: Throwable) {
                    Log.w(TAG, "the engine did not take what the WebRTC page said: $e")
                }
            }
        }, Handler(told.looper))
        view.postWebMessage(WebMessage("novra", arrayOf(ports[1])), Uri.parse("*"))
        port = ports[0]
        for (m in waiting) ports[0].postMessage(WebMessage(m))
        waiting.clear()
        Log.i(TAG, "the WebView's WebRTC (${version()}) for the WebRTC ways")
    }

    /** Loads the page, and gives up on it if it is not ready in a while. */
    private fun start() {
        try {
            load()
        } catch (e: Throwable) {
            giveUp("there is no WebView to open WebRTC channels: $e")
            return
        }
        main.postDelayed({ if (port == null && view != null) giveUp("the WebView's WebRTC page did not load") }, READY_WITHIN)
    }

    /** The ways set their channels up themselves, as Chrome does. */
    private fun giveUp(why: String) {
        Log.w(TAG, "$why; the WebRTC ways set their channels up themselves")
        service.webRTCGone()
        service.setWebRTC(null)
        waiting.clear()
        view?.destroy()
        view = null
    }

    private fun version(): String = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) WebView.getCurrentWebViewPackage()?.versionName ?: "?" else "?"
    } catch (e: Throwable) {
        "?"
    }

    companion object {
        private const val TAG = "Novra"
        private const val BASE = "https://novra.invalid/"
        private const val READY_WITHIN = 15_000L

        /**
         * Gives the engine the WebView's WebRTC at once: what it asks for
         * waits until the page is ready, a moment after. Where there is no
         * WebView, or its page does not load, it is taken back, and the
         * WebRTC ways set their channels up themselves, as Chrome does.
         */
        fun give(context: Context, service: Service) {
            val rtc = Rtc(context.applicationContext, service)
            service.setWebRTC(rtc)
            rtc.main.post { rtc.start() }
        }
    }
}

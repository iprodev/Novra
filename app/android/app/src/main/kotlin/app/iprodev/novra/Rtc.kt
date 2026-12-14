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
class Rtc private constructor(private val service: Service) : WebRTC {
    private val main = Handler(Looper.getMainLooper())

    /** Where the page's messages are given to the engine, which may wait to take them: not the main thread. */
    private val told = HandlerThread("novra-webrtc").apply { start() }

    private var view: WebView? = null
    private var port: WebMessagePort? = null

    override fun post(message: String) {
        main.post { port?.postMessage(WebMessage(message)) }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun load(context: Context) {
        val v = WebView(context)
        v.settings.javaScriptEnabled = true
        v.webViewClient = object : WebViewClient() {
            override fun onPageFinished(view: WebView, url: String?) {
                if (port != null) return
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
                service.setWebRTC(this@Rtc)
                Log.i(TAG, "the WebView's WebRTC (${versionOf(view.context)}) for the WebRTC ways")
            }
        }
        // Timers and the page go on while no screen shows it.
        v.resumeTimers()
        v.onResume()
        v.loadDataWithBaseURL(BASE, Mobile.webRTCPage(), "text/html", "utf-8", null)
        view = v
    }

    companion object {
        private const val TAG = "Novra"
        private const val BASE = "https://novra.invalid/"

        /**
         * Gives the engine the WebView's WebRTC once its page is loaded.
         * Where there is no WebView, or it cannot load, the WebRTC ways set
         * their channels up themselves, as Chrome does.
         */
        fun give(context: Context, service: Service) {
            val app = context.applicationContext
            Handler(Looper.getMainLooper()).post {
                try {
                    Rtc(service).load(app)
                } catch (e: Throwable) {
                    Log.w(TAG, "there is no WebView to open WebRTC channels; the ways set them up themselves: $e")
                }
            }
        }

        private fun versionOf(context: Context): String = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) WebView.getCurrentWebViewPackage()?.versionName ?: "?" else "?"
        } catch (e: Throwable) {
            "?"
        }
    }
}

// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import org.json.JSONObject

/**
 * The screen is Flutter's. This is what stands between it and the rest:
 * the engine's control API, the question the phone asks before an app may
 * be a VPN, and the little the app remembers about itself.
 */
class MainActivity : FlutterActivity() {
    private companion object {
        const val REQUEST_VPN = 1
        const val REQUEST_NOTIFICATIONS = 2
    }

    private val main = Handler(Looper.getMainLooper())
    private val background = Executors.newCachedThreadPool()
    private var events: EventChannel.EventSink? = null
    private val onEvent: (String) -> Unit = { event -> main.post { events?.success(event) } }
    private var asking: MethodChannel.Result? = null
    private var askingFor: String? = null

    /** The link the app was opened with, until the screen has taken it. */
    private var opened: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Engine.start(applicationContext)
        opened = linkOf(intent)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "novra/control").setMethodCallHandler(::onCall)
        EventChannel(messenger, "novra/events").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                events = sink
                Engine.addListener(onEvent)
            }

            override fun onCancel(arguments: Any?) {
                Engine.removeListener(onEvent)
                events = null
            }
        })
    }

    override fun onDestroy() {
        Engine.removeListener(onEvent)
        super.onDestroy()
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "call" -> {
                val method = call.argument<String>("method") ?: ""
                val params = call.argument<String>("params") ?: ""
                inBackground(result) { Engine.call(applicationContext, method, params) }
            }
            "connect" -> connect(call.argument<String>("profile") ?: "", result)
            "disconnect" -> inBackground(result) {
                Engine.call(applicationContext, "engine.disconnect")
                null
            }
            "pref.get" -> result.success(prefs().getString(call.argument<String>("key"), null))
            "pref.set" -> {
                prefs().edit().putString(call.argument<String>("key"), call.argument<String>("value")).apply()
                result.success(null)
            }
            "initialLink" -> {
                result.success(opened)
                opened = null
            }
            "appVersion" -> result.success(appVersion())
            else -> result.notImplemented()
        }
    }

    /** Runs what talks to the engine off the main thread, and answers on it. An error is the control API's, as JSON. */
    private fun inBackground(result: MethodChannel.Result, work: () -> String?) {
        background.execute {
            try {
                val answer = work()
                main.post { result.success(answer) }
            } catch (e: Exception) {
                main.post { result.error("api", e.message, null) }
            }
        }
    }

    private fun prefs() = getSharedPreferences("novra", Context.MODE_PRIVATE)

    /** The app's own version, as the release it came from was named. */
    @Suppress("DEPRECATION")
    private fun appVersion(): String =
        try {
            packageManager.getPackageInfo(packageName, 0).versionName ?: ""
        } catch (e: Exception) {
            ""
        }

    /** Connects a profile, after the phone has asked its owner whether this app may be a VPN. */
    private fun connect(profile: String, result: MethodChannel.Result) {
        val question = VpnService.prepare(this)
        if (question == null) {
            startVpn(profile)
            result.success(null)
            return
        }
        asking?.error("vpn_denied", "asked again before it was answered", null)
        asking = result
        askingFor = profile
        @Suppress("DEPRECATION")
        startActivityForResult(question, REQUEST_VPN)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_VPN) return
        val result = asking ?: return
        val profile = askingFor ?: ""
        asking = null
        askingFor = null
        if (resultCode == Activity.RESULT_OK) {
            startVpn(profile)
            result.success(null)
        } else {
            result.error("vpn_denied", "the VPN was not allowed", null)
        }
    }

    private fun startVpn(profile: String) {
        // The notification that says Novra is at work, and has the way to
        // stop it, needs to be allowed too; nothing waits for the answer.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST_NOTIFICATIONS)
        }
        val intent = Intent(this, NovraVpnService::class.java)
            .setAction(NovraVpnService.ACTION_CONNECT)
            .putExtra(NovraVpnService.EXTRA_PROFILE, profile)
        startService(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val link = linkOf(intent) ?: return
        val sink = events
        if (sink == null) {
            opened = link
        } else {
            sink.success(JSONObject().put("link", link).toString())
        }
    }

    private fun linkOf(intent: Intent?): String? {
        val data = intent?.data ?: return null
        return if (data.scheme == "novra") data.toString() else null
    }
}

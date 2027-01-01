// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.TelephonyManager
import com.google.zxing.integration.android.IntentIntegrator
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
 * be a VPN, the little the app remembers about itself, the phone's apps,
 * and its camera and pictures for QR codes.
 */
class MainActivity : FlutterActivity() {
    private companion object {
        const val REQUEST_VPN = 1
        const val REQUEST_NOTIFICATIONS = 2
        const val REQUEST_PICTURE = 3
        const val REQUEST_SAVE = 4
        const val REQUEST_OPEN = 5
    }

    private val main = Handler(Looper.getMainLooper())
    private val background = Executors.newCachedThreadPool()
    private var events: EventChannel.EventSink? = null
    private val onEvent: (String) -> Unit = { event -> main.post { events?.success(event) } }
    private var asking: MethodChannel.Result? = null
    private var askingFor: String? = null
    private var askingWay: Int = -1

    /** What waits for the camera's QR code, and for a picture with one. */
    private var scanning: MethodChannel.Result? = null
    private var picking: MethodChannel.Result? = null
    // A file being saved, with what goes in it, or opened.
    private var saving: MethodChannel.Result? = null
    private var savingText: String = ""
    private var opening: MethodChannel.Result? = null

    /** The link the app was opened with, until the screen has taken it. */
    private var opened: String? = null

    /** What the screen is to be told once it listens: why something shared gave no link. */
    private var notice: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Engine.start(applicationContext)
        opened = linkOf(intent)
        readShared(intent)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "novra/control").setMethodCallHandler(::onCall)
        EventChannel(messenger, "novra/events").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                events = sink
                Engine.addListener(onEvent)
                notice?.let { sink.success(JSONObject().put("shared", it).toString()) }
                notice = null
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
            "connect" -> connect(call.argument<String>("profile") ?: "", call.argument<Int>("way") ?: -1, result)
            "disconnect" -> inBackground(result) {
                Engine.disconnect(applicationContext, NovraVpnService.BY_APP)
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
            "abi" -> result.success(Build.SUPPORTED_ABIS.firstOrNull() ?: "")
            "country" -> result.success(country())
            "openUrl" -> {
                try {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("url") ?: "")))
                    result.success(null)
                } catch (e: Exception) {
                    result.error("api", e.message, null)
                }
            }
            "apps.list" -> inBackground(result) { Apps.list(applicationContext) }
            "qr.scan" -> scanQr(call.argument<String>("prompt") ?: "", result)
            "qr.picture" -> pickPicture(result)
            "file.save" -> saveFile(call.argument<String>("name") ?: "novra.json", call.argument<String>("text") ?: "", call.argument<String>("type") ?: "application/json", result)
            "file.open" -> openFile(result)
            "net.addresses" -> inBackground(result) { org.json.JSONArray(Net.addresses()).toString() }
            "vpn.settings" -> {
                try {
                    startActivity(Intent(android.provider.Settings.ACTION_VPN_SETTINGS))
                    result.success(null)
                } catch (e: Exception) {
                    result.error("api", e.message, null)
                }
            }
            "vpn.taken" -> result.success(Taken.look(applicationContext))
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

    /**
     * The country the phone is in, as its mobile network says, else its
     * SIM: a two-letter code, or "" on a phone with neither.
     */
    private fun country(): String =
        try {
            val phone = getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            phone.networkCountryIso.ifEmpty { phone.simCountryIso }.orEmpty().lowercase()
        } catch (e: Exception) {
            ""
        }

    /**
     * Connects a profile, after the phone has asked its owner whether this
     * app may be a VPN; over the profile's way [way] first, when it is not -1.
     */
    private fun connect(profile: String, way: Int, result: MethodChannel.Result) {
        val question = VpnService.prepare(this)
        if (question == null) {
            startVpn(profile, way)
            result.success(null)
            return
        }
        asking?.error("vpn_denied", "asked again before it was answered", null)
        asking = result
        askingFor = profile
        askingWay = way
        @Suppress("DEPRECATION")
        startActivityForResult(question, REQUEST_VPN)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
            REQUEST_VPN -> vpnAnswered(resultCode)
            IntentIntegrator.REQUEST_CODE -> scanned(resultCode, data)
            REQUEST_PICTURE -> picked(resultCode, data)
            REQUEST_SAVE -> fileSaved(resultCode, data)
            REQUEST_OPEN -> fileOpened(resultCode, data)
        }
    }

    /** Asks where to save a file of a type, by the phone's own screen for it, and writes text there; true once written, false when the user went back. */
    private fun saveFile(name: String, text: String, type: String, result: MethodChannel.Result) {
        saving?.success(false)
        saving = result
        savingText = text
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(type)
            .putExtra(Intent.EXTRA_TITLE, name)
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_SAVE)
        } catch (e: Exception) {
            saving = null
            result.error("api", e.message, null)
        }
    }

    private fun fileSaved(resultCode: Int, data: Intent?) {
        val result = saving ?: return
        saving = null
        val text = savingText
        savingText = ""
        val where = data?.data
        if (resultCode != Activity.RESULT_OK || where == null) {
            result.success(false)
            return
        }
        background.execute {
            val error = try {
                contentResolver.openOutputStream(where, "wt")?.use { it.write(text.toByteArray()) }
                    ?: throw Exception("the file could not be written")
                null
            } catch (e: Exception) {
                e.message ?: "the file could not be written"
            }
            main.post { if (error == null) result.success(true) else result.error("api", error, null) }
        }
    }

    /** Lets the user pick a file and answers with its text; nothing when none was picked. */
    private fun openFile(result: MethodChannel.Result) {
        opening?.success(null)
        opening = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("*/*")
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_OPEN)
        } catch (e: Exception) {
            opening = null
            result.error("api", e.message, null)
        }
    }

    private fun fileOpened(resultCode: Int, data: Intent?) {
        val result = opening ?: return
        opening = null
        val file = data?.data
        if (resultCode != Activity.RESULT_OK || file == null) {
            result.success(null)
            return
        }
        background.execute {
            try {
                // A backup is small; anything much larger is not one.
                val text = contentResolver.openInputStream(file)?.use { input ->
                    val bytes = input.readBytes()
                    if (bytes.size > 8 shl 20) throw Exception("the file is too large")
                    String(bytes)
                } ?: throw Exception("the file could not be read")
                main.post { result.success(text) }
            } catch (e: Exception) {
                main.post { result.error("api", e.message, null) }
            }
        }
    }

    private fun vpnAnswered(resultCode: Int) {
        val result = asking ?: return
        val profile = askingFor ?: ""
        val way = askingWay
        asking = null
        askingFor = null
        askingWay = -1
        if (resultCode == Activity.RESULT_OK) {
            startVpn(profile, way)
            result.success(null)
        } else {
            result.error("vpn_denied", "the VPN was not allowed", null)
        }
    }

    /**
     * Reads a QR code with the camera, in ZXing's own screen, which asks
     * for the camera when it may not use it yet. The answer is the code's
     * text, or nothing when the user went back.
     */
    private fun scanQr(prompt: String, result: MethodChannel.Result) {
        scanning?.success(null)
        scanning = result
        try {
            IntentIntegrator(this)
                .setDesiredBarcodeFormats(IntentIntegrator.QR_CODE)
                .setPrompt(prompt)
                .setBeepEnabled(false)
                .setOrientationLocked(false)
                // The screen that would say the camera was not allowed is
                // in English only; the app says it in the user's language.
                .addExtra("SHOW_MISSING_CAMERA_PERMISSION_DIALOG", false)
                .initiateScan()
        } catch (e: Exception) {
            scanning = null
            result.error("no_camera", e.message, null)
        }
    }

    private fun scanned(resultCode: Int, data: Intent?) {
        val result = scanning ?: return
        scanning = null
        if (data?.getBooleanExtra("MISSING_CAMERA_PERMISSION", false) == true) {
            result.error("no_camera", "the camera was not allowed", null)
            return
        }
        result.success(IntentIntegrator.parseActivityResult(resultCode, data)?.contents)
    }

    /** Lets the user pick a picture, and reads the QR code in it. Nothing is answered when none was picked. */
    private fun pickPicture(result: MethodChannel.Result) {
        picking?.success(null)
        picking = result
        val intent = Intent(Intent.ACTION_GET_CONTENT)
            .setType("image/*")
            .addCategory(Intent.CATEGORY_OPENABLE)
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_PICTURE)
        } catch (e: Exception) {
            picking = null
            result.error("no_pictures", e.message, null)
        }
    }

    private fun picked(resultCode: Int, data: Intent?) {
        val result = picking ?: return
        picking = null
        val picture = data?.data
        if (resultCode != Activity.RESULT_OK || picture == null) {
            result.success(null)
            return
        }
        background.execute {
            val text = try {
                Qr.read(contentResolver, picture)
            } catch (e: Exception) {
                null
            }
            main.post {
                if (text == null) {
                    result.error("no_qr", "no QR code could be read in the picture", null)
                } else {
                    result.success(text)
                }
            }
        }
    }

    private fun startVpn(profile: String, way: Int = -1) {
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
            .putExtra(NovraVpnService.EXTRA_WAY, way)
        startService(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        linkOf(intent)?.let(::offer)
        readShared(intent)
    }

    /** Offers a link's profile to be added: now if the screen listens, or when it asks. */
    private fun offer(link: String) {
        val sink = events
        if (sink == null) {
            opened = link
        } else {
            sink.success(JSONObject().put("link", link).toString())
        }
    }

    /** Tells the screen why what was shared gave no link: "no_qr" or "not_novra". */
    private fun tell(why: String) {
        val sink = events
        if (sink == null) {
            notice = why
        } else {
            sink.success(JSONObject().put("shared", why).toString())
        }
    }

    private fun linkOf(intent: Intent?): String? {
        val data = intent?.data ?: return null
        return if (data.scheme == "novra") data.toString() else null
    }

    /**
     * What another app shared with this one: a text with a novra:// link,
     * or a picture with a profile's QR code, read on the phone. The link
     * is offered to be added, as one opened.
     */
    private fun readShared(intent: Intent?) {
        if (intent == null || intent.action != Intent.ACTION_SEND) return
        val link = intent.getStringExtra(Intent.EXTRA_TEXT)?.let { Regex("novra://\\S+").find(it)?.value }
        if (link != null) {
            offer(link)
            return
        }
        // A picture may come with a caption: the picture is what counts.
        val picture = sharedPicture(intent)
        if (picture == null) {
            tell("not_novra")
            return
        }
        background.execute {
            val text = try {
                Qr.read(contentResolver, picture)?.trim()
            } catch (e: Exception) {
                null
            }
            main.post {
                when {
                    text == null -> tell("no_qr")
                    text.startsWith("novra://") -> offer(text)
                    else -> tell("not_novra")
                }
            }
        }
    }

    private fun sharedPicture(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }
}

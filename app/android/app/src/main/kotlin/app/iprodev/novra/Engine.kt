// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.PowerManager
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import app.iprodev.novra.engine.mobile.Host
import app.iprodev.novra.engine.mobile.Mobile
import app.iprodev.novra.engine.mobile.Service
import java.io.File
import java.util.concurrent.CopyOnWriteArraySet
import org.json.JSONObject

/**
 * The engine, which is Go, in this process. There is one for the app:
 * the screens, the VPN service and the quick-settings tile all talk to
 * it, through the control API (docs/control-api.md).
 */
object Engine : Host {
    private var service: Service? = null
    private lateinit var app: Context
    private val listeners = CopyOnWriteArraySet<(String) -> Unit>()

    /** The VPN service while it runs: the only thing the system gives a tunnel device to. */
    @Volatile
    var vpn: NovraVpnService? = null

    /** Starts the engine if it is not running. Its store is a directory of the app's own. */
    @Synchronized
    fun start(context: Context): Service {
        service?.let { return it }
        app = context.applicationContext
        // What the engine calls itself when it fetches a subscription: the
        // app and its version, for a panel to see which app its customers
        // use.
        val version = try {
            app.packageManager.getPackageInfo(app.packageName, 0).versionName ?: ""
        } catch (e: Exception) {
            ""
        }
        Mobile.setAgent("Novra/${version.ifEmpty { "dev" }} (android ${android.os.Build.VERSION.RELEASE})")
        val started = Mobile.start(File(app.filesDir, "novra").absolutePath, this)
        service = started
        // The WebView's WebRTC, for the WebRTC ways.
        Rtc.give(app, started)
        return started
    }

    /** Runs one method of the control API. Not for the main thread: connecting can take a while. */
    fun call(context: Context, method: String, params: String = ""): String =
        start(context).call(method, params)

    /** Disconnects, and has the engine's log say who asked for it, where that is known. */
    fun disconnect(context: Context, by: String?) {
        call(context, "engine.disconnect", if (by == null) "" else JSONObject().put("by", by).toString())
    }

    /** The engine's state, as the control API names it; "idle" if it cannot be asked. */
    fun state(context: Context): String = try {
        JSONObject(call(context, "engine.status")).optString("state", "idle")
    } catch (e: Exception) {
        "idle"
    }

    /** The profile to connect when nobody says which: the chosen one, or the first there is. */
    fun chosenProfile(context: Context): String? = try {
        val chosen = JSONObject(call(context, "settings.get")).optString("connect_on_start")
        val profiles = org.json.JSONArray(call(context, "profiles.list"))
        val ids = (0 until profiles.length()).map { profiles.getJSONObject(it).getString("id") }
        when {
            ids.contains(chosen) -> chosen
            ids.isNotEmpty() -> ids.first()
            else -> null
        }
    } catch (e: Exception) {
        null
    }

    fun networkChanged() {
        service?.networkChanged()
    }

    /**
     * Tells the engine whether the phone saves its battery (battery saver)
     * or its data (Data Saver, for this app): it checks no other ways
     * meanwhile. Asked again whenever either changes.
     */
    fun savingChanged(context: Context) {
        val running = service ?: return
        running.setSaving(saving(context.applicationContext))
    }

    private fun saving(context: Context): Boolean = try {
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val connectivity = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        power.isPowerSaveMode ||
            connectivity.restrictBackgroundStatus == ConnectivityManager.RESTRICT_BACKGROUND_STATUS_ENABLED
    } catch (e: Exception) {
        false
    }

    fun addListener(listener: (String) -> Unit) = listeners.add(listener)

    fun removeListener(listener: (String) -> Unit) = listeners.remove(listener)

    // What the engine asks of the app.

    override fun event(event: String) {
        for (listener in listeners) listener(event)
    }

    override fun openTun(name: String, mtu: Long, address4: String, address6: String, dns: String): Long {
        val running = vpn ?: throw Exception("the VPN service is not running")
        return running.openTun(mtu.toInt(), address4, address6, dns).toLong()
    }

    /** The resolvers of the network the phone is on. The app is outside its own VPN, so this is the network under it. */
    override fun resolvers(): String = try {
        val manager = app.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val servers = manager.getLinkProperties(manager.activeNetwork)?.dnsServers ?: emptyList()
        servers.mapNotNull { it.hostAddress }.joinToString(",")
    } catch (e: Exception) {
        ""
    }

    /**
     * The network the phone is on, where the phone knows it better than its
     * address does: a mobile network by the operator it is registered with
     * (its country and network codes, read with no permission), whose
     * addresses change from one connection to the next. Empty otherwise,
     * for the engine to name it by the address.
     */
    override fun network(): String = try {
        val manager = app.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val capabilities = manager.getNetworkCapabilities(manager.activeNetwork)
        if (capabilities == null || !capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) {
            ""
        } else {
            var phone = app.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            val data = SubscriptionManager.getDefaultDataSubscriptionId()
            if (data != SubscriptionManager.INVALID_SUBSCRIPTION_ID) phone = phone.createForSubscriptionId(data)
            val operator = phone.networkOperator ?: ""
            if (operator.length >= 5) "mobile ${operator.substring(0, 3)}-${operator.substring(3)}" else ""
        }
    } catch (e: Exception) {
        ""
    }
}

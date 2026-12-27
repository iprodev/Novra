// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.util.Log
import org.json.JSONObject

/**
 * That the phone took the VPN from Novra, until the next connection:
 * another VPN has its place, or it was turned off in the phone's
 * settings. The screen says which. Novra does not connect again by
 * itself: two VPNs would take the phone from each other without end.
 *
 * It is kept with the app's preferences, for no screen may be open when it
 * happens.
 */
object Taken {
    private const val TAG = "Novra"
    private const val PREF = "vpn.taken"

    /** Another VPN is up, or was since. */
    private const val OTHER = "other"

    /** None is, as far as was seen. */
    private const val OFF = "off"

    /**
     * How long after it was taken it is looked at what has its place: the
     * phone first takes one VPN down, this app's, and then lets the other
     * be made. One that connects before it is made comes up later still,
     * and is waited for ([watch]).
     */
    private const val SETTLES_MS = 700L

    private val main = Handler(Looper.getMainLooper())
    private var watching: ConnectivityManager.NetworkCallback? = null

    /** The phone took the VPN, just now. */
    fun now(context: Context) {
        val app = context.applicationContext
        main.post {
            keep(app, OFF)
            main.postDelayed({
                if (kept(app).isEmpty()) return@postDelayed // connected again meanwhile
                tell(look(app))
                watch(app)
            }, SETTLES_MS)
        }
    }

    /** Novra connects: what was said of the VPN is over. */
    fun over(context: Context) {
        val app = context.applicationContext
        main.post {
            unwatch(app)
            if (kept(app).isEmpty()) return@post
            keep(app, "")
            tell("")
        }
    }

    /** What the screen is to say: "other", "off", or "" where the phone took nothing. */
    fun look(context: Context): String {
        val app = context.applicationContext
        val was = kept(app)
        if (was != OFF || !anotherUp(app)) return was
        keep(app, OTHER)
        return OTHER
    }

    /** Waits for another VPN to come up, for as long as the app is there. */
    private fun watch(app: Context) {
        if (watching != null || kept(app) != OFF) return
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                main.post {
                    if (look(app) != OTHER) return@post
                    unwatch(app)
                    tell(OTHER)
                }
            }
        }
        try {
            val vpns = NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_VPN)
                .removeCapability(NetworkCapabilities.NET_CAPABILITY_NOT_VPN)
                .build()
            manager(app).registerNetworkCallback(vpns, callback)
            watching = callback
        } catch (e: Exception) {
            Log.w(TAG, "other VPNs are not watched for", e)
        }
    }

    private fun unwatch(app: Context) {
        val callback = watching ?: return
        watching = null
        try {
            manager(app).unregisterNetworkCallback(callback)
        } catch (e: Exception) {
            // It was not registered after all.
        }
    }

    /** Whether a VPN is up that is not this app's. The phone does not say whose it is. */
    private fun anotherUp(app: Context): Boolean = try {
        val manager = manager(app)
        @Suppress("DEPRECATION")
        manager.allNetworks.any { network ->
            val about = manager.getNetworkCapabilities(network)
            about != null && about.hasTransport(NetworkCapabilities.TRANSPORT_VPN) &&
                !(Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && about.ownerUid == Process.myUid())
        }
    } catch (e: Exception) {
        false
    }

    private fun manager(app: Context) = app.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager

    private fun prefs(app: Context) = app.getSharedPreferences("novra", Context.MODE_PRIVATE)

    private fun kept(app: Context): String = prefs(app).getString(PREF, "") ?: ""

    private fun keep(app: Context, what: String) = prefs(app).edit().putString(PREF, what).apply()

    private fun tell(what: String) = Engine.event(JSONObject().put("taken", what).toString())
}

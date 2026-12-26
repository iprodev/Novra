// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.VpnService
import android.os.Build
import android.os.PowerManager
import android.util.Log
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import org.json.JSONObject

/**
 * The VPN service: what Android needs there to be for an app to take the
 * phone's traffic. It does three things and nothing else. It asks the
 * engine to connect and to disconnect; it gets the tunnel device from the
 * system when the engine asks for one; and it is there, with its
 * notification, for as long as the engine is at work.
 */
class NovraVpnService : VpnService() {
    companion object {
        const val ACTION_CONNECT = "app.iprodev.novra.CONNECT"
        const val ACTION_DISCONNECT = "app.iprodev.novra.DISCONNECT"
        const val EXTRA_PROFILE = "profile"
        const val EXTRA_WAY = "way"

        /** Who asked to disconnect, as the engine's log is to say it ("engine.disconnect"). */
        const val EXTRA_BY = "by"
        const val BY_APP = "app"
        const val BY_NOTIFICATION = "notification"
        const val BY_TILE = "tile"
        const val BY_PHONE = "phone"
        private const val TAG = "Novra"
        private const val CHANNEL = "connection"
        private const val NOTIFICATION = 1
    }

    private val worker: ExecutorService = Executors.newSingleThreadExecutor()
    private val onEvent: (String) -> Unit = { event -> handle(event) }
    private var watching = false

    private val networks = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) = Engine.networkChanged()
        override fun onLost(network: Network) = Engine.networkChanged()
        override fun onLinkPropertiesChanged(network: Network, properties: LinkProperties) = Engine.networkChanged()
    }

    // Battery saver and Data Saver: while either is on, the engine checks
    // no other ways now and then.
    private val saving = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = Engine.savingChanged(context)
    }
    private var savingWatched = false

    override fun onCreate() {
        super.onCreate()
        Engine.vpn = this
        Engine.addListener(onEvent)
        try {
            // The app is outside its own VPN: its default network is the
            // one under the tunnel, whose changes the engine wants to hear of.
            (getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager).registerDefaultNetworkCallback(networks)
            watching = true
        } catch (e: Exception) {
            Log.w(TAG, "the phone's network is not watched", e)
        }
        try {
            val filter = IntentFilter().apply {
                addAction(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED)
                addAction(ConnectivityManager.ACTION_RESTRICT_BACKGROUND_CHANGED)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(saving, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(saving, filter)
            }
            savingWatched = true
        } catch (e: Exception) {
            Log.w(TAG, "battery and data saving are not watched", e)
        }
    }

    override fun onDestroy() {
        Engine.removeListener(onEvent)
        if (Engine.vpn === this) Engine.vpn = null
        if (watching) {
            try {
                (getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager).unregisterNetworkCallback(networks)
            } catch (e: Exception) {
                // It was not registered after all.
            }
        }
        if (savingWatched) {
            try {
                unregisterReceiver(saving)
            } catch (e: Exception) {
                // It was not registered after all.
            }
        }
        worker.shutdown()
        super.onDestroy()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_DISCONNECT) {
            val by = intent.getStringExtra(EXTRA_BY)
            worker.execute { disconnect(by) }
            return START_NOT_STICKY
        }
        Taken.over(this)
        // Asked by the app, with a profile; or started by the system, which
        // does that for an always-on VPN and says nothing about profiles.
        foreground(getString(R.string.state_connecting))
        val profile = intent?.getStringExtra(EXTRA_PROFILE)
        val way = intent?.getIntExtra(EXTRA_WAY, -1) ?: -1
        val byTheSystem = intent?.action != ACTION_CONNECT
        worker.execute { connect(profile, way, byTheSystem) }
        return START_STICKY
    }

    private fun connect(asked: String?, way: Int, keepTrying: Boolean) {
        try {
            val profile = asked ?: Engine.chosenProfile(this)
            if (profile == null) {
                Log.w(TAG, "there is no profile to connect")
                finish()
                return
            }
            Engine.savingChanged(this)
            val params = JSONObject().put("profile", profile).put("keep_trying", keepTrying)
            // The way a ping found soonest, tried first; only for the
            // profile it was found for.
            if (way >= 0 && asked != null) params.put("way", way)
            Engine.call(this, "engine.connect", params.toString())
        } catch (e: Exception) {
            // The engine says why to whoever listens; when it was already
            // connecting or connected, that stands.
            Log.w(TAG, "connecting: ${e.message}")
            if (!busy(Engine.state(this))) finish()
        }
    }

    private fun disconnect(by: String?) {
        try {
            Engine.disconnect(this, by)
        } catch (e: Exception) {
            Log.w(TAG, "disconnecting: ${e.message}")
        }
        finish()
    }

    /**
     * The user took the VPN away in the system's settings, or another VPN
     * took its place: the screen says which ([Taken]), and Novra stays
     * disconnected until it is asked to connect.
     */
    override fun onRevoke() {
        Taken.now(this)
        worker.execute { disconnect(BY_PHONE) }
    }

    private fun busy(state: String) = state != "idle" && state != "failed"

    /**
     * Which apps go through the tunnel, as the settings say: all of them
     * (the default), only those chosen, or all but those chosen. This app
     * never does, so that what carries the tunnel does not go into it:
     * left out, or not let in. An app chosen that is no longer installed
     * is passed over.
     */
    private fun chooseApps(builder: Builder) {
        val prefs = getSharedPreferences("novra", Context.MODE_PRIVATE)
        val mode = prefs.getString(Apps.PREF_MODE, Apps.MODE_ALL) ?: Apps.MODE_ALL
        val chosen = Apps.chosen(prefs.getString(Apps.PREF_LIST, null)).filter { it != packageName }
        var allowed = 0
        when (mode) {
            Apps.MODE_ONLY -> for (app in chosen) {
                try {
                    builder.addAllowedApplication(app)
                    allowed++
                } catch (e: PackageManager.NameNotFoundException) {
                    Log.d(TAG, "$app is not installed")
                }
            }
            Apps.MODE_EXCEPT -> for (app in chosen) {
                try {
                    builder.addDisallowedApplication(app)
                } catch (e: PackageManager.NameNotFoundException) {
                    Log.d(TAG, "$app is not installed")
                }
            }
        }
        // With none let in, everything would go in: only this app is kept
        // out then, as when all go through.
        if (mode != Apps.MODE_ONLY || allowed == 0) {
            builder.addDisallowedApplication(packageName)
        }
    }

    private fun handle(event: String) {
        val status = try {
            JSONObject(event).optJSONObject("status") ?: return
        } catch (e: Exception) {
            return
        }
        when (val state = status.optString("state")) {
            // Not said to be connected while nothing comes through.
            "connected" -> show(getString(if (status.optBoolean("stalled")) R.string.state_stalled else R.string.state_connected))
            "connecting", "reconnecting" -> show(getString(R.string.state_connecting))
            "idle", "failed" -> finish()
            else -> Log.d(TAG, "state $state")
        }
    }

    private fun finish() {
        try {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (e: Exception) {
            // Not in the foreground.
        }
        stopSelf()
    }

    /**
     * Gets a tunnel device from the system for the engine, which owns its
     * descriptor from then on. Everything goes into the device except this
     * app's own traffic, which is what carries the tunnel.
     */
    fun openTun(mtu: Int, address4: String, address6: String, dns: String): Int {
        // Asking whether the phone's owner has to be asked is also what
        // tells the system that this app is about to be the VPN.
        if (prepare(this) != null) {
            throw Exception("the phone has not been told that Novra may be a VPN: open the app and connect from there")
        }
        val builder = Builder().setSession("Novra").setMtu(mtu)
        val (v4, bits4) = prefix(address4)
        builder.addAddress(v4, bits4).addRoute("0.0.0.0", 0)
        val (v6, bits6) = prefix(address6)
        builder.addAddress(v6, bits6).addRoute("::", 0)
        builder.addDnsServer(dns)
        chooseApps(builder)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) builder.setMetered(false)
        builder.setConfigureIntent(openApp())
        val device = builder.establish()
            ?: throw Exception("the phone did not give a VPN: it was not allowed, or another VPN is always on")
        return device.detachFd()
    }

    private fun prefix(text: String): Pair<String, Int> {
        val parts = text.split("/")
        return Pair(parts[0], parts[1].toInt())
    }

    private fun openApp(): PendingIntent = PendingIntent.getActivity(
        this, 0, Intent(this, MainActivity::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun notification(text: String): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, getString(R.string.channel_connection), NotificationManager.IMPORTANCE_LOW),
            )
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val stop = PendingIntent.getService(
            this, 1, Intent(this, NovraVpnService::class.java).setAction(ACTION_DISCONNECT).putExtra(EXTRA_BY, BY_NOTIFICATION),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        @Suppress("DEPRECATION")
        return builder
            .setSmallIcon(R.drawable.ic_stat)
            .setContentTitle("Novra")
            .setContentText(text)
            .setContentIntent(openApp())
            .setOngoing(true)
            .addAction(Notification.Action.Builder(null, getString(R.string.action_disconnect), stop).build())
            .build()
    }

    private fun foreground(text: String) {
        shown = text
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(NOTIFICATION, notification(text), ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED)
            } else {
                startForeground(NOTIFICATION, notification(text))
            }
        } catch (e: Exception) {
            // The VPN keeps the service alive all the same; only the
            // notification is missing.
            Log.w(TAG, "no foreground notification", e)
        }
    }

    /** The text the notification has, so that a status that changes nothing of it does not update it. */
    @Volatile private var shown = ""

    /** The notification with text, unless it has that already: a status also comes while connecting, whenever the ways being tried change. */
    private fun show(text: String) {
        if (text == shown) return
        shown = text
        notify(text)
    }

    private fun notify(text: String) {
        try {
            (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).notify(NOTIFICATION, notification(text))
        } catch (e: Exception) {
            Log.w(TAG, "the notification was not updated", e)
        }
    }
}

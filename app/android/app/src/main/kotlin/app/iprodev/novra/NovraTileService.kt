// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import android.app.PendingIntent
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import java.util.concurrent.Executors

/** The tile in the phone's quick settings: connects the chosen profile, and disconnects. */
class NovraTileService : TileService() {
    private val main = Handler(Looper.getMainLooper())
    private val background = Executors.newSingleThreadExecutor()
    private val onEvent: (String) -> Unit = { _ -> refresh() }

    override fun onStartListening() {
        super.onStartListening()
        Engine.addListener(onEvent)
        refresh()
    }

    override fun onStopListening() {
        Engine.removeListener(onEvent)
        super.onStopListening()
    }

    override fun onDestroy() {
        background.shutdown()
        super.onDestroy()
    }

    private fun refresh() {
        background.execute {
            val state = Engine.state(applicationContext)
            main.post {
                val tile = qsTile ?: return@post
                tile.state = if (state == "idle" || state == "failed") Tile.STATE_INACTIVE else Tile.STATE_ACTIVE
                tile.label = "Novra"
                tile.updateTile()
            }
        }
    }

    override fun onClick() {
        super.onClick()
        background.execute {
            val state = Engine.state(applicationContext)
            main.post {
                if (state != "idle" && state != "failed") {
                    startService(
                        Intent(this, NovraVpnService::class.java)
                            .setAction(NovraVpnService.ACTION_DISCONNECT)
                            .putExtra(NovraVpnService.EXTRA_BY, NovraVpnService.BY_TILE),
                    )
                } else if (VpnService.prepare(this) != null) {
                    // The phone has to ask first, and only a screen can be asked on.
                    openApp()
                } else {
                    val connect = Intent(this, NovraVpnService::class.java)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) startForegroundService(connect) else startService(connect)
                }
            }
        }
    }

    private fun openApp() {
        val intent = Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startActivityAndCollapse(PendingIntent.getActivity(this, 2, intent, PendingIntent.FLAG_IMMUTABLE))
        } else {
            @Suppress("DEPRECATION", "StartActivityAndCollapseDeprecated")
            startActivityAndCollapse(intent)
        }
    }
}

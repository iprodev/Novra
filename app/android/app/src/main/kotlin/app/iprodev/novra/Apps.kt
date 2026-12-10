// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import java.io.ByteArrayOutputStream
import org.json.JSONArray
import org.json.JSONObject

/**
 * The apps on the phone that can be chosen to go through the tunnel, or
 * not: those with a place among the phone's apps (a launcher entry), and a
 * few of the system's that carry other apps' traffic, as Android lets this
 * app see them (the <queries> of the manifest).
 */
object Apps {
    /** Where the settings keep what was chosen: the mode and the apps, a JSON list of package names. */
    const val PREF_MODE = "apps.mode"
    const val PREF_LIST = "apps.list"
    const val MODE_ALL = "all"
    const val MODE_ONLY = "only"
    const val MODE_EXCEPT = "except"

    /**
     * The system's apps that are not among the phone's apps but carry
     * other apps' traffic: Google Play services brings many apps'
     * notifications, the Play Store their updates, and the download
     * manager what apps hand it to download. Each is named in the
     * manifest's <queries>.
     */
    val SYSTEM = listOf("com.google.android.gms", "com.android.vending", "com.android.providers.downloads")

    fun chosen(list: String?): List<String> {
        if (list.isNullOrEmpty()) return emptyList()
        return try {
            val array = JSONArray(list)
            (0 until array.length()).map { array.getString(it) }
        } catch (e: Exception) {
            emptyList()
        }
    }

    /** The apps, as JSON: a list of {package, name, icon}, the icon a small PNG in base64. */
    @Suppress("DEPRECATION")
    fun list(context: Context): String {
        val pm = context.packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val found = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(launcher, PackageManager.ResolveInfoFlags.of(0))
        } else {
            pm.queryIntentActivities(launcher, 0)
        }
        val apps = LinkedHashMap<String, JSONObject>()
        for (info in found) {
            val name = info.activityInfo.packageName
            if (name == context.packageName || apps.containsKey(name)) continue
            apps[name] = JSONObject()
                .put("package", name)
                .put("name", info.loadLabel(pm).toString())
                .put("icon", icon(info.loadIcon(pm)))
        }
        for (name in SYSTEM) {
            if (apps.containsKey(name)) continue
            try {
                val info = pm.getApplicationInfo(name, 0)
                apps[name] = JSONObject()
                    .put("package", name)
                    .put("name", pm.getApplicationLabel(info).toString())
                    .put("icon", icon(pm.getApplicationIcon(info)))
                    .put("system", true)
            } catch (e: PackageManager.NameNotFoundException) {
                // Not on this phone.
            }
        }
        val out = JSONArray()
        for (app in apps.values.sortedBy { it.getString("name").lowercase() }) out.put(app)
        return out.toString()
    }

    private fun icon(drawable: android.graphics.drawable.Drawable): String {
        return try {
            val size = 72
            val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            drawable.setBounds(0, 0, size, size)
            drawable.draw(canvas)
            val bytes = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, bytes)
            android.util.Base64.encodeToString(bytes.toByteArray(), android.util.Base64.NO_WRAP)
        } catch (e: Exception) {
            ""
        }
    }
}

// SPDX-License-Identifier: AGPL-3.0-or-later

package app.iprodev.novra

import java.net.Inet4Address
import java.net.NetworkInterface

/** The phone's own addresses on the networks other devices can reach it on. */
object Net {
    /**
     * The IPv4 addresses of the phone's interfaces that are up, other than
     * its own loopback and the tunnel's: its Wi-Fi, the hotspot it makes,
     * a cable. Each is said with the interface's name, "192.168.1.23 wlan0".
     */
    fun addresses(): List<String> {
        val out = mutableListOf<String>()
        for (nif in NetworkInterface.getNetworkInterfaces()?.toList() ?: emptyList()) {
            if (!nif.isUp || nif.isLoopback || nif.isVirtual || nif.isPointToPoint) continue
            if (nif.name.startsWith("tun") || nif.name.startsWith("rmnet") || nif.name.startsWith("ccmni")) continue
            for (address in nif.inetAddresses.toList()) {
                if (address is Inet4Address && !address.isLoopbackAddress && !address.isLinkLocalAddress) {
                    out.add("${address.hostAddress} ${nif.name}")
                }
            }
        }
        return out
    }
}

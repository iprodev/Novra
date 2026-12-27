// SPDX-License-Identifier: AGPL-3.0-or-later

package test.other.vpn;

import android.content.Intent;
import android.net.VpnService;
import android.os.ParcelFileDescriptor;
import android.util.Log;

/** A tunnel that everything goes into and nothing comes out of. */
public class Vpn extends VpnService {
    private ParcelFileDescriptor device;

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        device = new Builder().setSession("Another VPN").addAddress("10.99.0.2", 24).addRoute("0.0.0.0", 0).establish();
        Log.i("OtherVpn", device == null ? "no VPN was given" : "up");
        return START_NOT_STICKY;
    }
}

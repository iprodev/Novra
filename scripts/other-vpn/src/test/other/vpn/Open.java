// SPDX-License-Identifier: AGPL-3.0-or-later

package test.other.vpn;

import android.app.Activity;
import android.content.Intent;
import android.net.VpnService;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;

/** Takes the VPN as it is opened, and brings its own up AFTER ms later, as a VPN that connects first does. */
public class Open extends Activity {
    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        if (VpnService.prepare(this) != null) {
            Log.e("OtherVpn", "the phone would have to ask first");
            finish();
            return;
        }
        Log.i("OtherVpn", "the VPN is this app's");
        new Handler(Looper.getMainLooper()).postDelayed(
            () -> startService(new Intent(this, Vpn.class)), getIntent().getIntExtra("after", 0));
    }
}

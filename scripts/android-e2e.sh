#!/bin/bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# The app on an Android emulator, against a real server on this machine.
#
#   scripts/android-e2e.sh path/to/app-x86_64-release.apk
#
# Needs an emulator that adb can reach and that lets adb be root (an AOSP
# image), Go and python3. What it does:
#
#   - runs novra-server here, and two web servers on this machine's own
#     address, on ports 8082 and 8083;
#   - gives the app a profile for that server and the rule "refuse port
#     8083 there", by writing its store as the novra command writes it;
#   - starts the app's VPN service the way the system starts an always-on
#     VPN, and waits for the engine to say it is connected;
#   - asks, as an application on the phone would: the web server answers
#     through the tunnel, the refused port is refused, and a name is
#     looked up and reached through the tunnel;
#   - opens the screen and checks that it found the engine;
#   - disconnects, and checks that the phone's traffic is its own again;
#   - connects and disconnects once more from the tile in the quick
#     settings;
#   - shares a picture of the profile's QR code with the app, which reads
#     it and offers the link;
#   - lets only the shell's apps through the tunnel, then all but them,
#     as the screen of the apps chooses, and checks that the shell's
#     traffic goes in, then around;
#   - connects to a server of the newer kind over XHTTP without TLS,
#     through a tap here, and checks that the requests are Chrome's
#     network stack's, built into the app;
#   - connects over WebRTC, and checks that the WebView's own WebRTC
#     opened the data channel;
#   - connects over WebRTC through a TURN relay, the way straight to the
#     server stopped on the phone.
set -euo pipefail

APK=${1:?the APK to test}
PKG=app.iprodev.novra
HERE=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
pids=()

finish() {
	status=$?
	if [ "$status" -ne 0 ]; then
		echo "--- the phone's log ---"
		# The emulator's graphics write their own lines under the
		# engine's tag.
		adb logcat -d -t 2000 GoLog:V Novra:V flutter:V AndroidRuntime:E '*:S' 2>/dev/null | grep -v 's_gl' | tail -n 200 || true
		echo "--- the phone's network ---"
		adb shell "ip -o -s link show | grep -v ' lo:'; ip rule" 2>/dev/null | head -n 60 || true
		echo "--- novra-server ---"
		tail -n 30 "$WORK/server.log" 2>/dev/null || true
	fi
	for pid in "${pids[@]}"; do kill "$pid" 2>/dev/null || true; done
	exit "$status"
}
trap finish EXIT

say() { echo "== $*"; }
fail() {
	echo "FAILED: $*" >&2
	exit 1
}

# What the phone's applications see: the last line of what a web server
# on this machine answers, or nothing.
cat > "$WORK/ask.sh" <<'ASK'
#!/system/bin/sh
printf 'GET / HTTP/1.0\r\nHost: %s\r\n\r\n' "$1" | nc -w 10 "$1" "$2" 2>/dev/null | tail -n 1
ASK
ask() { adb shell su shell sh /data/local/tmp/ask.sh "$1" "${2:-8082}" | tr -d '\r'; }

say "the server's side, on this machine"
# The server, and the command line client the app's store is written with:
# both at the versions go.mod names, the client from the core the app's
# own engine is.
(cd "$HERE" && go build -o "$WORK/" github.com/iprodev/novracore/cmd/novra github.com/iprodev/novraserver/cmd/novra-server)
"$WORK/novra-server" version
# This machine's own address: the phone reaches it through the emulator's
# network, and the server's relay reaches it as itself.
HOST=$(ip -4 route get 1.1.1.1 | sed -n 's/.* src \([0-9.]*\).*/\1/p')
[ -n "$HOST" ] || fail "this machine's address could not be found"
mkdir "$WORK/www" && echo "novra-e2e-page" > "$WORK/www/index.html"
for port in 8082 8083; do
	(cd "$WORK/www" && exec python3 -m http.server "$port" --bind 0.0.0.0) > /dev/null 2>&1 &
	pids+=($!)
done
"$WORK/novra-server" keygen -key "$WORK/key" > /dev/null
"$WORK/novra-server" run -zone t.example -key "$WORK/key" -listen 0.0.0.0:5399 -allow-private > "$WORK/server.log" 2>&1 &
pids+=($!)
# The emulator reaches this machine's loopback as 10.0.2.2.
link=$("$WORK/novra-server" link -zone t.example -key "$WORK/key" -resolver 10.0.2.2:5399 -name Emulator)

say "the app's store, as the novra command writes it"
store="$WORK/store"
id=$("$WORK/novra" profile add -dir "$store" "$link")
"$WORK/novra" settings set -dir "$store" tun.enabled true
"$WORK/novra" settings set -dir "$store" socks5.listen off
"$WORK/novra" settings set -dir "$store" connect_on_start "$id"
"$WORK/novra" settings set -dir "$store" health.targets "$HOST:8082"
"$WORK/novra" settings set -dir "$store" routing.rules "[{\"ip\":[\"$HOST\"],\"port\":[\"8083\"],\"action\":\"block\"}]"

say "the phone"
adb wait-for-device
adb root > /dev/null
adb wait-for-device
adb install -r "$APK" > /dev/null
adb push "$WORK/ask.sh" /data/local/tmp/ask.sh > /dev/null
adb logcat -c || true
# A phone that has just started takes a moment to be on its network.
for _ in $(seq 1 40); do
	[ "$(ask "$HOST" 8082)" = "novra-e2e-page" ] && break
	sleep 3
done
if [ "$(ask "$HOST" 8082)" != "novra-e2e-page" ]; then
	echo "this machine: $HOST; from here: $(curl -s -m 5 "http://$HOST:8082/" || echo nothing)"
	adb shell "id; su shell id; ip -4 addr show | grep inet; ip route; which nc toybox" || true
	adb shell "su shell sh -c 'printf \"GET / HTTP/1.0\r\n\r\n\" | nc -w 5 $HOST 8082; echo status \$?'" || true
	adb shell "su shell sh -c 'printf \"GET / HTTP/1.0\r\n\r\n\" | nc -w 5 10.0.2.2 8082; echo status \$?'" || true
	fail "before any VPN the phone does not reach this machine's web server"
fi
[ "$(ask "$HOST" 8083)" = "novra-e2e-page" ] || fail "before any VPN the phone does not reach the port that will be refused"

adb push "$store" /data/local/tmp/novra-store > /dev/null
adb shell "mkdir -p /data/data/$PKG/files && rm -rf /data/data/$PKG/files/novra && cp -r /data/local/tmp/novra-store /data/data/$PKG/files/novra && chown -R \$(stat -c %u:%g /data/data/$PKG) /data/data/$PKG/files && restorecon -R /data/data/$PKG/files"

say "connecting, the way the system starts an always-on VPN"
adb shell appops set "$PKG" ACTIVATE_VPN allow
adb shell am start-foreground-service -n "$PKG/.NovraVpnService" > /dev/null
for _ in $(seq 1 60); do
	adb logcat -d -s GoLog:V 2>/dev/null | grep -q "msg=connected" && break
	sleep 2
done
adb logcat -d -s GoLog:V | grep "msg=connected" | tail -n 1 | grep -q "tun=" || fail "the engine did not say it is connected with a tunnel device"
adb logcat -d -s GoLog:V | grep "msg=connected" | tail -n 1

say "what the phone's applications get"
# The system gives a VPN the phone's traffic a moment after it gives the
# app the device. The port the rules refuse stops answering when it has.
for _ in $(seq 1 20); do
	[ -z "$(ask "$HOST" 8083)" ] && break
	sleep 1
done
got=$(ask "$HOST" 8083)
[ -z "$got" ] || fail "the port the rules refuse answered: '$got'"
# The client here ends its side as soon as it has asked, which a stream
# in the tunnel cannot pass on: the answer has to come all the same.
got=$(ask "$HOST" 8082)
[ "$got" = "novra-e2e-page" ] || fail "through the tunnel the web server answered: '$got'"
echo "through the tunnel: $got; the refused port: refused"
# A name: looked up by the engine through the tunnel, over HTTPS at
# 1.1.1.1, and reached through the tunnel. The request is left open for a
# while: example.com's servers answer nothing to a request whose sender
# ended its side at once (from this machine, without the tunnel, as well),
# and since core v0.18.0 the end of a request goes through as it is. Since
# core v0.70.0 the DNS way starts at 8 queries a second, so the lookup over
# HTTPS and the connection take several seconds before the request leaves:
# it is left open for 20, lest it arrive together with its end.
got=$(adb shell su shell sh -c "'(printf \"HEAD / HTTP/1.0\r\nHost: example.com\r\n\r\n\"; sleep 20) | nc -w 40 example.com 80 2>/dev/null | head -n 1'" | tr -d '\r')
case "$got" in
HTTP/1.*) echo "example.com answered: $got" ;;
*)
	# What went wrong: the name, or the way there. From this machine,
	# without the tunnel; and whether the phone finds the name at all.
	echo "this machine: $( (printf 'HEAD / HTTP/1.0\r\nHost: example.com\r\n\r\n'; sleep 5) | nc -w 15 example.com 80 2>&1 | head -n 1)"
	echo "the phone, the name: $(adb shell su shell ping -c 1 -W 3 example.com 2>&1 | head -n 1)"
	adb logcat -d -s GoLog:V | tail -n 20 || true
	fail "a name was not reached through the tunnel: '$got'"
	;;
esac

say "the screen finds the engine"
adb shell am start -n "$PKG/.MainActivity" > /dev/null
for _ in $(seq 1 30); do
	adb logcat -d -s flutter:V 2>/dev/null | grep -q "novra: ready" && break
	sleep 2
done
ready=$(adb logcat -d -s flutter:V | grep "novra: ready" | tail -n 1 | tr -d '\r')
echo "$ready"
echo "$ready" | grep -q "1 profiles, connected" || fail "the screen did not find the engine connected: $(adb logcat -d -s flutter:V | grep novra: | tail -n 2)"
# The engine in the app is the core go.mod names, and says so itself; the
# app says its own version, which is the release's.
core=$(cd "$HERE" && go list -m -f '{{.Version}}' github.com/iprodev/novracore)
echo "$ready" | grep -q "engine novra $core\$" || fail "the engine in the app does not say it is the core $core"
echo "$ready" | grep -Eq "app [0-9]+\.[0-9]+\.[0-9]+, " || fail "the app does not say its own version"

say "a picture of a QR code shared with the app"
# As a messenger hands one over: the picture is read on the phone, and the
# profile of the link in it is offered to be added (the app logs the
# link's length, never the link).
command -v qrencode > /dev/null || sudo apt-get install -y -qq qrencode > /dev/null
qrencode -l L -s 6 -m 4 -o "$WORK/qr.png" "$link"
adb shell "mkdir -p /data/data/$PKG/cache"
adb push "$WORK/qr.png" "/data/data/$PKG/cache/qr.png" > /dev/null
adb shell "chown \$(stat -c %u:%g /data/data/$PKG) /data/data/$PKG/cache/qr.png && restorecon /data/data/$PKG/cache/qr.png"
adb logcat -c || true
adb shell am start -a android.intent.action.SEND -t image/png --eu android.intent.extra.STREAM "file:///data/data/$PKG/cache/qr.png" -n "$PKG/.MainActivity" > /dev/null
for _ in $(seq 1 20); do
	adb logcat -d -s flutter:V 2>/dev/null | grep -q "novra: a link to add" && break
	sleep 1
done
got=$(adb logcat -d -s flutter:V | grep "novra: a link to add" | tail -n 1 | tr -d '\r')
echo "$got"
echo "$got" | grep -q "novra: a link to add, ${#link} characters" || fail "the picture of the QR code did not offer its link (${#link} characters): '$got'"
adb shell input keyevent KEYCODE_BACK

say "disconnecting"
adb shell am start-service -n "$PKG/.NovraVpnService" -a "$PKG.DISCONNECT" > /dev/null
for _ in $(seq 1 20); do
	[ "$(ask "$HOST" 8083)" = "novra-e2e-page" ] && break
	sleep 1
done
[ "$(ask "$HOST" 8083)" = "novra-e2e-page" ] || fail "after disconnecting the phone's traffic is not its own again"

say "the tile in the quick settings"
TILE="$PKG/$PKG.NovraTileService"
adb shell cmd statusbar add-tile "$TILE"
adb shell cmd statusbar expand-settings
sleep 2
adb shell cmd statusbar click-tile "$TILE"
for _ in $(seq 1 30); do
	[ -z "$(ask "$HOST" 8083)" ] && break
	sleep 1
done
[ -z "$(ask "$HOST" 8083)" ] || fail "after the tile was touched the phone's traffic is still its own"
got=$(ask "$HOST" 8082)
[ "$got" = "novra-e2e-page" ] || fail "connected from the tile, the web server answered: '$got'"
adb shell cmd statusbar click-tile "$TILE"
for _ in $(seq 1 20); do
	[ "$(ask "$HOST" 8083)" = "novra-e2e-page" ] && break
	sleep 1
done
[ "$(ask "$HOST" 8083)" = "novra-e2e-page" ] || fail "after the tile was touched again the phone's traffic is not its own again"
adb shell cmd statusbar collapse
echo "the tile connects and disconnects"

say "the apps that go through the tunnel"
# What the screen of the apps keeps, where the VPN reads it when it
# starts: the app is stopped first, since it reads its preferences once.
choose_apps() {
	adb shell am force-stop "$PKG"
	cat > "$WORK/novra.xml" <<XML
<?xml version='1.0' encoding='utf-8' standalone='yes' ?>
<map>
    <string name="apps.mode">$1</string>
    <string name="apps.list">[&quot;com.android.shell&quot;]</string>
</map>
XML
	adb push "$WORK/novra.xml" /data/local/tmp/novra.xml > /dev/null
	adb shell "mkdir -p /data/data/$PKG/shared_prefs && cp /data/local/tmp/novra.xml /data/data/$PKG/shared_prefs/novra.xml && chown -R \$(stat -c %u:%g /data/data/$PKG) /data/data/$PKG/shared_prefs && restorecon -R /data/data/$PKG/shared_prefs"
	adb logcat -c || true
	adb shell am start-foreground-service -n "$PKG/.NovraVpnService" > /dev/null
	for _ in $(seq 1 60); do
		adb logcat -d -s GoLog:V 2>/dev/null | grep -q "msg=connected" && break
		sleep 2
	done
	adb logcat -d -s GoLog:V | grep -q "msg=connected" || fail "with the apps chosen ($1), the engine did not say it is connected"
}
disconnect() {
	adb shell am start-service -n "$PKG/.NovraVpnService" -a "$PKG.DISCONNECT" > /dev/null
	for _ in $(seq 1 20); do
		[ "$(ask "$HOST" 8083)" = "novra-e2e-page" ] && break
		sleep 1
	done
	[ "$(ask "$HOST" 8083)" = "novra-e2e-page" ] || fail "after disconnecting the phone's traffic is not its own again"
}
# Only the shell: its traffic goes in, where the rules refuse the port.
choose_apps only
for _ in $(seq 1 20); do
	[ -z "$(ask "$HOST" 8083)" ] && break
	sleep 1
done
got=$(ask "$HOST" 8083)
[ -z "$got" ] || fail "with only the shell let in, the port the rules refuse answered it: '$got'"
got=$(ask "$HOST" 8082)
[ "$got" = "novra-e2e-page" ] || fail "with only the shell let in, through the tunnel the web server answered: '$got'"
echo "only the shell let in: its traffic goes through the tunnel"
disconnect
# All but the shell: connected, and its traffic is its own all the while.
choose_apps except
sleep 5
for _ in $(seq 1 8); do
	got=$(ask "$HOST" 8083)
	[ "$got" = "novra-e2e-page" ] || fail "with the shell left out, its traffic went into the tunnel: '$got'"
	sleep 1
done
echo "the shell left out: its traffic is its own while the tunnel is up"
disconnect
adb shell "rm -f /data/data/$PKG/shared_prefs/novra.xml"

say "an XHTTP way, by Chrome's network stack"
# A server from its file, with one way: XHTTP without TLS. The phone
# reaches it through a tap here, which keeps the start of what each
# connection says.
cat > "$WORK/tap.py" <<'TAP'
import socket, sys, threading
listen, to, log = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
lock = threading.Lock()
def pipe(src, dst, keep):
    seen = 0
    try:
        while True:
            b = src.recv(65536)
            if not b:
                break
            if keep and seen < 4096:
                with lock, open(log, "ab") as f:
                    f.write(b[:4096 - seen])
                seen += len(b)
            dst.sendall(b)
    except OSError:
        pass
    for s in (src, dst):
        try:
            s.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass
server = socket.socket()
server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
server.bind(("0.0.0.0", listen))
server.listen(64)
while True:
    c, _ = server.accept()
    u = socket.create_connection(("127.0.0.1", to))
    threading.Thread(target=pipe, args=(c, u, True), daemon=True).start()
    threading.Thread(target=pipe, args=(u, c, False), daemon=True).start()
TAP
xdir="$WORK/xhttp"
mkdir "$xdir"
"$WORK/novra-server" init -bare -config "$xdir/config.json" -address 10.0.2.2 -api 127.0.0.1:5401 -allow-private > /dev/null
"$WORK/novra-server" ways add xhttp -plain -port 8881 -config "$xdir/config.json" > /dev/null
# The link sends the phone to the tap, which goes on to the way.
python3 -I - "$xdir/config.json" <<'PY'
import json, sys
path = sys.argv[1]
f = json.load(open(path))
f["inbounds"][0]["address"] = "10.0.2.2:8880"
json.dump(f, open(path, "w"), indent=2)
PY
xlink=$("$WORK/novra-server" user add phone -config "$xdir/config.json" | grep -o 'novra://[^ ]*' | head -n 1)
[ -n "$xlink" ] || fail "the newer server gave no link"
python3 -I "$WORK/tap.py" 8880 8881 "$WORK/tap.log" &
pids+=($!)
"$WORK/novra-server" run -config "$xdir/config.json" > "$WORK/xserver.log" 2>&1 &
pids+=($!)
xstore="$WORK/xstore"
xid=$("$WORK/novra" profile add -dir "$xstore" "$xlink")
"$WORK/novra" settings set -dir "$xstore" tun.enabled true
"$WORK/novra" settings set -dir "$xstore" socks5.listen off
"$WORK/novra" settings set -dir "$xstore" connect_on_start "$xid"
"$WORK/novra" settings set -dir "$xstore" health.targets "$HOST:8082"
"$WORK/novra" settings set -dir "$xstore" routing.rules "[{\"ip\":[\"$HOST\"],\"port\":[\"8083\"],\"action\":\"block\"}]"
adb shell am force-stop "$PKG"
adb push "$xstore" /data/local/tmp/novra-xstore > /dev/null
adb shell "rm -rf /data/data/$PKG/files/novra && cp -r /data/local/tmp/novra-xstore /data/data/$PKG/files/novra && chown -R \$(stat -c %u:%g /data/data/$PKG) /data/data/$PKG/files && restorecon -R /data/data/$PKG/files"
adb logcat -c || true
adb shell am start-foreground-service -n "$PKG/.NovraVpnService" > /dev/null
for _ in $(seq 1 60); do
	adb logcat -d -s GoLog:V 2>/dev/null | grep -q "msg=connected" && break
	sleep 2
done
adb logcat -d -s GoLog:V | grep -q "msg=connected" || fail "over XHTTP, the engine did not say it is connected"
adb logcat -d -s Novra:V | grep "Chrome's network stack" | tail -n 1
adb logcat -d -s Novra:V | grep -q "Chrome's network stack [0-9]" || fail "Chrome's network stack was not given to the engine: $(adb logcat -d -s Novra:V | tail -n 5)"
for _ in $(seq 1 20); do
	[ -z "$(ask "$HOST" 8083)" ] && break
	sleep 1
done
[ -z "$(ask "$HOST" 8083)" ] || fail "over XHTTP, the port the rules refuse answered"
got=$(ask "$HOST" 8082)
[ "$got" = "novra-e2e-page" ] || fail "over XHTTP, through the tunnel the web server answered: '$got'"
# What the requests said, as a filter sees them: Chrome's, by the
# languages it asks for and the encodings it takes (brotli only over
# HTTPS, as Chrome), which the engine's own client does not say.
grep -a "^GET \|^POST " "$WORK/tap.log" | head -n 2 || true
grep -aq "^Accept-Language: " "$WORK/tap.log" || fail "the XHTTP requests were not Chrome's: $(head -c 600 "$WORK/tap.log")"
grep -aiq "^Accept-Encoding: gzip, deflate" "$WORK/tap.log" || fail "the XHTTP requests did not take what Chrome takes: $(head -c 600 "$WORK/tap.log")"
grep -aq "Chrome/[0-9]" "$WORK/tap.log" || fail "the XHTTP requests did not say they are Chrome's"
echo "over XHTTP without TLS, by Chrome's network stack: $got"
disconnect

say "a WebRTC way, by the WebView's WebRTC"
# A server from its file, with one way: WebRTC, on UDP. The phone opens
# its data channels with the WebView's own RTCPeerConnection.
wdir="$WORK/webrtc"
mkdir "$wdir"
"$WORK/novra-server" init -bare -config "$wdir/config.json" -address 10.0.2.2 -api 127.0.0.1:5402 -allow-private > /dev/null
"$WORK/novra-server" ways add webrtc -port 7882 -config "$wdir/config.json" > /dev/null
wlink=$("$WORK/novra-server" user add phone -config "$wdir/config.json" | grep -o 'novra://[^ ]*' | head -n 1)
[ -n "$wlink" ] || fail "the WebRTC server gave no link"
"$WORK/novra-server" run -config "$wdir/config.json" > "$WORK/wserver.log" 2>&1 &
pids+=($!)
wstore="$WORK/wstore"
wid=$("$WORK/novra" profile add -dir "$wstore" "$wlink")
"$WORK/novra" settings set -dir "$wstore" tun.enabled true
"$WORK/novra" settings set -dir "$wstore" socks5.listen off
"$WORK/novra" settings set -dir "$wstore" connect_on_start "$wid"
"$WORK/novra" settings set -dir "$wstore" health.targets "$HOST:8082"
"$WORK/novra" settings set -dir "$wstore" routing.rules "[{\"ip\":[\"$HOST\"],\"port\":[\"8083\"],\"action\":\"block\"}]"
adb shell am force-stop "$PKG"
adb push "$wstore" /data/local/tmp/novra-wstore > /dev/null
adb shell "rm -rf /data/data/$PKG/files/novra && cp -r /data/local/tmp/novra-wstore /data/data/$PKG/files/novra && chown -R \$(stat -c %u:%g /data/data/$PKG) /data/data/$PKG/files && restorecon -R /data/data/$PKG/files"
adb logcat -c || true
adb shell am start-foreground-service -n "$PKG/.NovraVpnService" > /dev/null
for _ in $(seq 1 60); do
	adb logcat -d -s GoLog:V 2>/dev/null | grep -q "msg=connected" && break
	sleep 2
done
adb logcat -d -s Novra:V | grep "WebRTC" | tail -n 2 || true
adb logcat -d -s GoLog:V | grep -q "msg=connected" || fail "over WebRTC, the engine did not say it is connected: $(adb logcat -d -s GoLog:V | tail -n 8)"
adb logcat -d -s Novra:V | grep -q "the WebView's WebRTC (" || fail "the WebView's WebRTC was not given to the engine: $(adb logcat -d -s Novra:V | tail -n 5)"
adb logcat -d -s GoLog:V | grep -q "the device's own WebRTC opens the data channels" || fail "the WebRTC way did not use the WebView's WebRTC"
for _ in $(seq 1 20); do
	[ -z "$(ask "$HOST" 8083)" ] && break
	sleep 1
done
[ -z "$(ask "$HOST" 8083)" ] || fail "over WebRTC, the port the rules refuse answered"
got=$(ask "$HOST" 8082)
[ "$got" = "novra-e2e-page" ] || fail "over WebRTC, through the tunnel the web server answered: '$got'"
echo "over WebRTC, by the WebView's WebRTC: $got"
disconnect

say "a WebRTC way through a TURN relay"
# The server's TURN way relays to the WebRTC way at the address the phone
# knows it by, 10.0.2.2, which this machine is given too. The phone's
# packets to the WebRTC way itself are stopped, so only the relay carries.
sudo ip addr add 10.0.2.2/32 dev lo 2> /dev/null || true
"$WORK/novra-server" ways add turn -port 3478 -peers 10.0.2.2 -config "$wdir/config.json" > /dev/null
"$WORK/novra-server" ways relay 1 add own -config "$wdir/config.json" > /dev/null
kill "${pids[-1]}" 2> /dev/null || true
sleep 1
"$WORK/novra-server" run -config "$wdir/config.json" > "$WORK/tserver.log" 2>&1 &
pids+=($!)
tlink=$("$WORK/novra-server" user show phone -config "$wdir/config.json" | grep -o 'novra://[^ ]*' | head -n 1)
[ -n "$tlink" ] || fail "the server with a relay gave no link"
tstore="$WORK/tstore"
tid=$("$WORK/novra" profile add -dir "$tstore" "$tlink")
"$WORK/novra" settings set -dir "$tstore" tun.enabled true
"$WORK/novra" settings set -dir "$tstore" socks5.listen off
"$WORK/novra" settings set -dir "$tstore" connect_on_start "$tid"
"$WORK/novra" settings set -dir "$tstore" health.targets "$HOST:8082"
adb shell iptables -I OUTPUT -p udp -d 10.0.2.2 --dport 7882 -j DROP
adb shell am force-stop "$PKG"
adb push "$tstore" /data/local/tmp/novra-tstore > /dev/null
adb shell "rm -rf /data/data/$PKG/files/novra && cp -r /data/local/tmp/novra-tstore /data/data/$PKG/files/novra && chown -R \$(stat -c %u:%g /data/data/$PKG) /data/data/$PKG/files && restorecon -R /data/data/$PKG/files"
adb logcat -c || true
adb shell am start-foreground-service -n "$PKG/.NovraVpnService" > /dev/null
for _ in $(seq 1 60); do
	adb logcat -d -s GoLog:V 2>/dev/null | grep -q "msg=connected" && break
	sleep 2
done
adb logcat -d -s GoLog:V | grep "msg=connected" | tail -n 1 || true
adb logcat -d -s GoLog:V | grep -q 'msg=connected.*webrtc:relay' || fail "through the relay, the engine did not say it is connected: $(adb logcat -d -s GoLog:V | tail -n 8)"
got=$(ask "$HOST" 8082)
[ "$got" = "novra-e2e-page" ] || fail "through the relay, the web server answered: '$got'"
echo "over WebRTC through a TURN relay, by the WebView's WebRTC: $got"
adb shell iptables -D OUTPUT -p udp -d 10.0.2.2 --dport 7882 -j DROP
disconnect

adb shell pidof "$PKG" > /dev/null || fail "the app is gone"
if adb logcat -d -s AndroidRuntime:E | grep -q "$PKG"; then
	fail "the app crashed: $(adb logcat -d -s AndroidRuntime:E | tail -n 20)"
fi
say "all of it worked"

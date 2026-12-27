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
#   - disconnects from the app's button and from the notification, has
#     another VPN (scripts/other-vpn) take Novra's place, and turns Novra off
#     in the phone's settings: the engine's log says each time who it was, the
#     screen what the phone did, and only that, and Novra does not connect
#     again by itself;
#   - shares pictures of QR codes with the app, the profile's and a short
#     link's, which reads them and offers the links;
#   - lets only the shell's apps through the tunnel, then all but them,
#     as the screen of the apps chooses, and checks that the shell's
#     traffic goes in, then around;
#   - connects to a server of the newer kind over XHTTP without TLS,
#     through a tap here, and checks that the requests say what a
#     browser's do;
#   - connects over WebRTC, and checks that the WebView's own WebRTC
#     opened the data channel;
#   - connects over WebRTC through a TURN relay, the way straight to the
#     server stopped on the phone;
#   - sends the first message of a way through a CDN behind one with another
#     name, as the app may only if the system lets it.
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
# A name: looked up by the engine through the tunnel at 1.1.1.1 (over
# plain DNS on TCP, the way here riding on DNS; over HTTPS on other ways),
# and reached through the tunnel. The request is left open for a while:
# example.com's servers answer nothing to a request whose sender ended its
# side at once (from this machine, without the tunnel, as well), and since
# core v0.18.0 the end of a request goes through as it is.
got=$(adb shell su shell sh -c "'(printf \"HEAD / HTTP/1.0\r\nHost: example.com\r\n\r\n\"; sleep 5) | nc -w 15 example.com 80 2>/dev/null | head -n 1'" | tr -d '\r')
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
adb shell "mkdir -p /data/data/$PKG/cache"
picture_of() {
	qrencode -l L -s 6 -m 4 -o "$WORK/qr.png" "$1"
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
	echo "$got" | grep -q "novra: a link to add, ${#1} characters" || fail "the picture of the QR code did not offer its link (${#1} characters): '$got'"
	adb shell input keyevent KEYCODE_BACK
}
picture_of "$link"
# A short link's, of a server that there is not, and one of those codes that
# ZXing reads only upside down (Qr.kt).
picture_of "novra://$(cat "$HERE/scripts/e2e-qr.txt")"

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
# What the engine's log says of who disconnected last, since it was emptied.
who() { adb logcat -d -s GoLog:V | grep 'msg=disconnecting' | tail -n 1 | tr -d '\r'; }
who | grep -q 'the quick settings tile' || fail "disconnected from the tile, the engine's log says: '$(who)'"
if adb logcat -d -s flutter:V | grep 'novra: the phone took the VPN'; then fail "disconnected from the tile, the screen was told that the phone did it"; fi
echo "the tile connects and disconnects: $(who)"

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
# The app is stopped first: a running one keeps what it read, and would write it again.
adb shell am force-stop "$PKG"
adb shell "rm -f /data/data/$PKG/shared_prefs/novra.xml"

say "who disconnected, and a VPN that the phone took"
# What the screen was told that the phone did with the VPN.
taken() { adb logcat -d -s flutter:V | grep -o 'novra: the phone took the VPN, [a-z]*' | sed 's/.*, //' | tr '\n' ' '; }
up() { adb logcat -d -s GoLog:V 2>/dev/null | grep -c 'msg=connected' || true; }
connect() {
	adb logcat -c || true
	adb shell am start-foreground-service -n "$PKG/.NovraVpnService" > /dev/null
	for _ in $(seq 1 60); do
		[ "$(up)" -gt 0 ] && return 0
		sleep 1
	done
	fail "the engine did not say it is connected"
}
# What is on the screen: "at TEXT..." says where the first thing is that has one
# of these for a line of its text, or of what it is called; "has TEXT" whether
# anything on it says so.
cat > "$WORK/ui.py" <<'PY'
import re, sys
import xml.etree.ElementTree as ET
try:
    nodes = list(ET.parse(sys.argv[1]).iter("node"))
except (ET.ParseError, OSError):
    sys.exit(2)
says = [(n, [x.strip() for a in ("text", "content-desc") for x in n.get(a, "").splitlines() if x.strip()]) for n in nodes]
if sys.argv[2] == "has":
    sys.exit(0 if any(sys.argv[3] in x for _, lines in says for x in lines) else 1)
if sys.argv[2] == "all":
    print(" | ".join(x for _, lines in says for x in lines)[:1500])
    sys.exit()
for want in sys.argv[3:]:
    for n, lines in says:
        if want.lower() in [x.lower() for x in lines]:
            x0, y0, x1, y1 = map(int, re.findall(r"\d+", n.get("bounds")))
            print((x0 + x1) // 2, (y0 + y1) // 2)
            sys.exit()
PY
look() {
	adb shell uiautomator dump /data/local/tmp/ui.xml > /dev/null 2>&1 || true
	adb shell cat /data/local/tmp/ui.xml > "$WORK/ui.xml" 2> /dev/null || true
}
tap() { # touches the first thing there is of these
	for _ in $(seq 1 15); do
		look
		at=$(python3 -I "$WORK/ui.py" "$WORK/ui.xml" at "$@" || true)
		if [ -n "$at" ]; then
			# shellcheck disable=SC2086 # two numbers
			adb shell input tap $at
			return 0
		fi
		sleep 1
	done
	echo "on the screen: $(python3 -I "$WORK/ui.py" "$WORK/ui.xml" all || true)"
	return 1
}
OTHERS="Another VPN took Novra's place. Close it and connect again."
OFFS="Novra's VPN was turned off on the phone."
screen() { # that the app's home page says $1 of the VPN, or, with nothing, neither
	local here=${1:-Servers} # the name of another page of the app, at the bottom of this one
	adb shell am start -n "$PKG/.MainActivity" > /dev/null
	for _ in $(seq 1 15); do
		sleep 1
		look
		python3 -I "$WORK/ui.py" "$WORK/ui.xml" has "$here" && break
	done
	python3 -I "$WORK/ui.py" "$WORK/ui.xml" has "$here" || fail "the screen does not say '$here': $(python3 -I "$WORK/ui.py" "$WORK/ui.xml" all)"
	for text in "$OTHERS" "$OFFS"; do
		[ "$text" != "${1:-}" ] || continue
		if python3 -I "$WORK/ui.py" "$WORK/ui.xml" has "$text"; then fail "the screen says '$text'"; fi
	done
}
# The screen as it is, for a person to look at.
picture() {
	mkdir -p "${SCREENS:=$WORK/screens}"
	adb exec-out screencap -p > "$SCREENS/$1.png" || true
}
awaits() { # what, for how many seconds, and what is to say that it is so
	local what=$1 most=$2
	shift 2
	for _ in $(seq 1 "$most"); do
		if "$@"; then return 0; fi
		sleep 1
	done
	fail "$what: $(adb logcat -d -s GoLog:V flutter:V | tail -n 12)"
}
says() { who | grep -q "$1"; }
stays() { # that Novra is down, and stays so, with what this phone did said as $1
	sleep 15
	[ "$(up)" = 1 ] || fail "Novra connected again by itself: $(adb logcat -d -s GoLog:V | grep 'msg=connected')"
	[ "$(adb logcat -d -s GoLog:V | grep -c 'msg=disconnecting')" = 1 ] || fail "it disconnected more than once: $(adb logcat -d -s GoLog:V | grep msg=disconnecting)"
	[ "$(taken)" = "$1" ] || fail "of the VPN the screen was told '$(taken)', and not '$1'"
}

# The notification is shown only once the phone was asked for it.
adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS
adb shell am start -n "$PKG/.MainActivity" > /dev/null
connect
tap "Disconnect" || fail "the app's button was not found"
awaits "disconnected with the app's button" 20 says "the app's button"
stays ""
screen
echo "$(who)"

connect
adb shell cmd statusbar expand-notifications
sleep 2
tap "Disconnect" || { tap "Expand" && tap "Disconnect"; } || fail "the notification's button was not found"
awaits "disconnected from the notification" 20 says "the notification"
adb shell cmd statusbar collapse
stays ""
screen
echo "$(who)"

# Another VPN takes the phone's as soon as it is opened, and is up itself some
# seconds later, as one that connects first.
OTHER=test.other.vpn
"$HERE/scripts/other-vpn/build.sh" "$WORK/other.apk"
adb install -r "$WORK/other.apk" > /dev/null
adb shell appops set "$OTHER" ACTIVATE_VPN allow
adb shell am start -n "$PKG/.MainActivity" > /dev/null
connect
adb shell am start -n "$OTHER/.Open" --ei after 4000 > /dev/null
awaits "another VPN took the phone's" 20 says "the phone"
stays "off other "
adb logcat -d -s OtherVpn:V | grep -q ': up' || fail "the other VPN is not up: $(adb logcat -d -s OtherVpn:V)"
screen "$OTHERS"
picture taken-other
echo "$(who); the screen was told: $(taken)"
adb shell am force-stop "$OTHER"
adb uninstall "$OTHER" > /dev/null

# Turned off in the phone's own settings.
connect
[ -z "$(taken)" ] || fail "connected again, the screen was told '$(taken)'"
adb shell am start -a android.settings.VPN_SETTINGS > /dev/null
tap "Novra" || fail "the phone's VPN settings do not list Novra"
sleep 1
tap "Disconnect" || fail "the phone's VPN settings do not offer to disconnect Novra"
awaits "disconnected in the phone's settings" 20 says "the phone"
stays "off "
screen "$OFFS"
picture taken-off
echo "$(who); the screen was told: $(taken)"
# Its button opens those settings again.
tap "The phone's VPN settings" || fail "the screen has no button for the phone's VPN settings"
awaits "the phone's VPN settings opened" 10 sh -c "adb shell dumpsys activity activities | grep -i 'ResumedActivity' | grep -qi 'com.android.settings'"
# With the next connection it is gone. (The settings are left as a person leaves them.)
adb shell input keyevent KEYCODE_BACK
connect
screen
picture connected-again
disconnect

# What the way in from the VPN's device costs the phone, and that what goes
# through it is whole. For this branch alone, which is for trying a change of
# the core's.
layer() {
	say "the device layer"
	local bytes=60000000 big none
	head -c $bytes /dev/urandom > "$WORK/www/big"
	big=$(sha256sum < "$WORK/www/big" | cut -d' ' -f1)
	none=$(head -c $bytes /dev/zero | sha256sum | cut -d' ' -f1)
	cat > "$WORK/layer.py" <<'LAYER'
import hashlib, socket, threading, time
def serve(port, fn):
    s = socket.socket()
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(("0.0.0.0", port))
    s.listen(16)
    while True:
        c, _ = s.accept()
        threading.Thread(target=fn, args=(c,), daemon=True).start()
def sink(c):  # says how much it got, and its sum
    h, n = hashlib.sha256(), 0
    while True:
        b = c.recv(65536)
        if not b:
            break
        h.update(b)
        n += len(b)
    c.sendall(("%d %s\n" % (n, h.hexdigest())).encode())
    c.close()
def paced(c):  # 50 Mbit/s for ten seconds
    c.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    start, sent = time.time(), 0
    while time.time() - start < 10:
        c.sendall(b"x" * 14000)
        sent += 14000
        time.sleep(max(0, start + sent * 8 / 50e6 - time.time()))
    c.close()
threading.Thread(target=serve, args=(8084, sink), daemon=True).start()
serve(8085, paced)
LAYER
	python3 -I "$WORK/layer.py" &
	pids+=($!)
	cat > "$WORK/layer.sh" <<'LAYER'
#!/system/bin/sh
# layer.sh WHAT COMMAND: how long it takes, what it says, what the app's
# processes took, and the packets the device was given and gave
cpu() { for p in $(pidof app.iprodev.novra); do sed 's/.*) //' /proc/$p/stat; done | awk '{t += $12 + $13} END {print t}'; }
tun() { sed -n 's/^ *tun0: *//p' /proc/net/dev | awk '{print $1, $2, $9, $10}'; }
what=$1
now() { cut -d' ' -f1 /proc/uptime; } # the shell's sums are of 32 bits
c0=$(cpu); t0=$(now); d0=$(tun)
said=$(su shell sh -c "$2")
t1=$(now); c1=$(cpu); d1=$(tun)
echo "$d0 $d1 $((c1 - c0)) $t0 $t1" | awk -v what="$what" -v said="$said" '{
  printf "%s: %.2f s, processor %.2f s (%.1f %% of a core); to the apps %d packets of %d bytes, from them %d of %d; %s\n", what, $11 - $10, $9 / 100, $9 / ($11 - $10 + 0.001),
    $6 - $2, ($5 - $1) / ($6 - $2 + 0.001), $8 - $4, ($7 - $3) / ($8 - $4 + 0.001), said}'
LAYER
	adb push "$WORK/layer.sh" /data/local/tmp/layer.sh > /dev/null
	echo "kernel $(adb shell uname -r | tr -d '\r'), $(adb shell nproc | tr -d '\r') processors; $(adb shell ip link show tun0 | head -n 1 | tr -d '\r')"
	local i got
	for i in 1 2 3; do
		got=$(adb shell sh /data/local/tmp/layer.sh download "\"printf 'GET /big HTTP/1.0\r\n\r\n' | nc -w 20 $HOST 8082 | tail -c $bytes | sha256sum | cut -c1-64\"" | tr -d '\r')
		echo "$got"
		echo "$got" | grep -q "$big" || fail "what was downloaded is not what was there ($big)"
		got=$(adb shell sh /data/local/tmp/layer.sh upload "\"head -c $bytes /dev/zero | nc -w 60 $HOST 8084\"" | tr -d '\r')
		echo "$got"
		echo "$got" | grep -q "$bytes $none" || fail "what was uploaded did not arrive whole"
		adb shell sh /data/local/tmp/layer.sh 50mbit "\"nc -w 20 $HOST 8085 < /dev/null | wc -c\"" | tr -d '\r'
	done
	adb logcat -d -s GoLog:V | grep -i "large packet" || echo "nothing said of large packets"
}

say "an XHTTP way without TLS"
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
for _ in $(seq 1 20); do
	[ -z "$(ask "$HOST" 8083)" ] && break
	sleep 1
done
[ -z "$(ask "$HOST" 8083)" ] || fail "over XHTTP, the port the rules refuse answered"
got=$(ask "$HOST" 8082)
[ "$got" = "novra-e2e-page" ] || fail "over XHTTP, through the tunnel the web server answered: '$got'"
# What the requests said, as a filter sees them: what a browser's do.
grep -a "^GET \|^POST " "$WORK/tap.log" | head -n 2 || true
for said in "User-Agent: Mozilla/.* Chrome/[0-9]" "Accept-Language: " "Accept-Encoding: gzip, deflate"; do
	grep -aq "^$said" "$WORK/tap.log" || fail "the XHTTP requests did not say '$said': $(head -c 600 "$WORK/tap.log")"
done
echo "over XHTTP without TLS: $got"
layer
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

say "a way through a CDN, behind another name"
# A server from its file, with one way: a WebSocket through a CDN, which a
# TLS front here stands in for. The first message goes behind another
# that names another site and goes through one router. How that is done
# (pages given to a socket, vmsplice and splice) an app may do or be killed
# for by the system: this is what is looked at. Where the emulator's network
# has a router the message is lost there, as it is to be, and the way comes
# up; where it has none it arrives, and the engine says so.
cdir="$WORK/cdn"
mkdir "$cdir"
cat > "$cdir/front.go" <<'FRONT'
package main

import (
	"crypto/tls"
	"log"
	"net/http"
	"net/http/httputil"
	"net/url"
	"os"
)

func main() {
	to, err := url.Parse("http://127.0.0.1:" + os.Args[2])
	if err != nil {
		log.Fatal(err)
	}
	s := &http.Server{
		Addr:    ":" + os.Args[1],
		Handler: httputil.NewSingleHostReverseProxy(to),
		TLSConfig: &tls.Config{NextProtos: []string{"http/1.1"}, GetConfigForClient: func(h *tls.ClientHelloInfo) (*tls.Config, error) {
			log.Printf("asked for %s", h.ServerName)
			return nil, nil
		}},
	}
	log.Fatal(s.ListenAndServeTLS(os.Args[3], os.Args[4]))
}
FRONT
(cd "$cdir" && go build -o front front.go)
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 2 -subj "/CN=cdn.novra.test" \
	-addext "subjectAltName=DNS:cdn.novra.test" -keyout "$cdir/front.key" -out "$cdir/front.pem" 2> /dev/null
"$WORK/novra-server" init -bare -config "$cdir/config.json" -address 10.0.2.2 -api 127.0.0.1:5403 -allow-private > /dev/null
"$WORK/novra-server" ways add cdn -host cdn.novra.test -port 8884 -config "$cdir/config.json" > /dev/null
clink=$("$WORK/novra-server" user add phone -config "$cdir/config.json" | grep -o 'novra://[^ ]*' | head -n 1)
[ -n "$clink" ] || fail "the server behind a CDN gave no link"
"$WORK/novra-server" run -config "$cdir/config.json" > "$WORK/cserver.log" 2>&1 &
pids+=($!)
"$cdir/front" 8444 8884 "$cdir/front.pem" "$cdir/front.key" > "$WORK/front.log" 2>&1 &
pids+=($!)
cstore="$WORK/cstore"
cid=$("$WORK/novra" profile add -dir "$cstore" "$clink")
# Of its ways the one behind another name, sent to the front.
python3 -I - "$cstore" "$cid" "$cdir/front.pem" <<'PY'
import json, pathlib, sys
store, name, ca = pathlib.Path(sys.argv[1]), sys.argv[2], open(sys.argv[3]).read()
found = 0
for path in store.rglob("*.json"):
    f = json.loads(path.read_text())
    profile = f.get("profile", f) if isinstance(f, dict) else {}
    if profile.get("id") != name or "chains" not in profile:
        continue
    profile["chains"] = [c for c in profile["chains"] if (c.get("session", {}).get("hello") or {}).get("as") == "decoy"]
    for c in profile["chains"]:
        c["session"].update(server="10.0.2.2:8444", ca=ca)
        found += 1
    path.write_text(json.dumps(f))
assert found == 1, found
PY
"$WORK/novra" settings set -dir "$cstore" tun.enabled true
"$WORK/novra" settings set -dir "$cstore" socks5.listen off
"$WORK/novra" settings set -dir "$cstore" connect_on_start "$cid"
"$WORK/novra" settings set -dir "$cstore" health.targets "$HOST:8082"
"$WORK/novra" settings set -dir "$cstore" cdn.names '["www.other.test"]'
"$WORK/novra" settings set -dir "$cstore" cdn.ttl 1
adb shell am force-stop "$PKG"
adb push "$cstore" /data/local/tmp/novra-cstore > /dev/null
adb shell "rm -rf /data/data/$PKG/files/novra && cp -r /data/local/tmp/novra-cstore /data/data/$PKG/files/novra && chown -R \$(stat -c %u:%g /data/data/$PKG) /data/data/$PKG/files && restorecon -R /data/data/$PKG/files"
adb logcat -c || true
adb shell am start-foreground-service -n "$PKG/.NovraVpnService" > /dev/null
behind='a decoy went ahead to the CDN, and it answered'
arrived='the decoy arrived at the server'
for _ in $(seq 1 60); do
	adb logcat -d -s GoLog:V 2>/dev/null | grep -q "$arrived\|msg=connected" && break
	sleep 2
done
engine=$(adb shell pidof "$PKG" || true)
[ -n "$engine" ] || fail "the app is gone, the system not having let it send a message behind another: $(adb logcat -d | grep -i "sigsys\|fatal signal\|seccomp" | tail -n 5)"
if adb logcat -d -s GoLog:V | grep -q "msg=connected"; then
	adb logcat -d -s GoLog:V | grep -q "$behind" || fail "the way came up with no other name shown: $(adb logcat -d -s GoLog:V | tail -n 8)"
	got=$(ask "$HOST" 8082)
	[ "$got" = "novra-e2e-page" ] || fail "behind another name, the web server answered: '$got'"
	if grep -q "www.other.test" "$WORK/front.log"; then fail "the other name arrived at the CDN, and the way came up all the same"; fi
	echo "behind another name, which was lost on the way: $got"
else
	adb logcat -d -s GoLog:V | grep -q "$arrived" || fail "no message was sent behind another: $(adb logcat -d -s GoLog:V | tail -n 12)"
	grep -q "www.other.test" "$WORK/front.log" || fail "the engine says the other name arrived, and the front did not see it: $(tail -n 5 "$WORK/front.log")"
	echo "the other name was sent; no router here for it to be lost at"
fi
disconnect

adb shell pidof "$PKG" > /dev/null || fail "the app is gone"
if adb logcat -d -s AndroidRuntime:E | grep -q "$PKG"; then
	fail "the app crashed: $(adb logcat -d -s AndroidRuntime:E | tail -n 20)"
fi
say "all of it worked"

#!/bin/bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# The app on an Android emulator, against a real server on this machine.
#
#   scripts/android-e2e.sh path/to/app-x86_64-release.apk
#
# Needs an emulator that adb can reach and that lets adb be root (an AOSP
# image), Go, python3 and sudo. What it does:
#
#   - runs novra-server here, and a web server on addresses only this
#     machine has (198.51.100.1 and .3, put on the loopback interface);
#   - gives the app a profile for that server and the rule "refuse
#     198.51.100.3", by writing its store as the novra command writes it;
#   - starts the app's VPN service the way the system starts an always-on
#     VPN, and waits for the engine to say it is connected;
#   - asks, as an application on the phone would: the web server answers
#     through the tunnel, the refused address is refused, and a name is
#     looked up and reached through the tunnel;
#   - opens the screen and checks that it found the engine;
#   - disconnects, and checks that the phone's traffic is its own again.
set -euo pipefail

APK=${1:?the APK to test}
PKG=io.github.iprodev.novra
HERE=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
pids=()

finish() {
	status=$?
	if [ "$status" -ne 0 ]; then
		echo "--- the phone's log ---"
		adb logcat -d -t 400 GoLog:V Novra:V flutter:V AndroidRuntime:E '*:S' 2>/dev/null | tail -n 200 || true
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
(cd "$HERE" && go build -o "$WORK/" ./cmd/novra ./cmd/novra-server)
sudo ip addr add 198.51.100.1/32 dev lo 2>/dev/null || true
sudo ip addr add 198.51.100.3/32 dev lo 2>/dev/null || true
mkdir "$WORK/www" && echo "novra-e2e-page" > "$WORK/www/index.html"
(cd "$WORK/www" && exec python3 -m http.server 8082 --bind 0.0.0.0) > /dev/null 2>&1 &
pids+=($!)
"$WORK/novra-server" keygen -key "$WORK/key" > /dev/null
"$WORK/novra-server" run -zone t.example -key "$WORK/key" -listen 0.0.0.0:5399 -allow-private > "$WORK/server.log" 2>&1 &
pids+=($!)
# The emulator reaches this machine as 10.0.2.2.
link=$("$WORK/novra-server" link -zone t.example -key "$WORK/key" -resolver 10.0.2.2:5399 -name Emulator)

say "the app's store, as the novra command writes it"
store="$WORK/store"
id=$("$WORK/novra" profile add -dir "$store" "$link")
"$WORK/novra" settings set -dir "$store" tun.enabled true
"$WORK/novra" settings set -dir "$store" socks5.listen off
"$WORK/novra" settings set -dir "$store" connect_on_start "$id"
"$WORK/novra" settings set -dir "$store" health.targets 198.51.100.1:8082
"$WORK/novra" settings set -dir "$store" routing.rules '[{"ip":["198.51.100.3"],"action":"block"}]'

say "the phone"
adb wait-for-device
adb root > /dev/null
adb wait-for-device
adb install -r "$APK" > /dev/null
adb push "$WORK/ask.sh" /data/local/tmp/ask.sh > /dev/null
adb logcat -c || true
[ "$(ask 198.51.100.1)" = "novra-e2e-page" ] || fail "before any VPN the phone does not reach this machine's web server"
[ "$(ask 198.51.100.3)" = "novra-e2e-page" ] || fail "before any VPN the phone does not reach the address that will be refused"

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
got=$(ask 198.51.100.1)
[ "$got" = "novra-e2e-page" ] || fail "through the tunnel the web server answered: '$got'"
got=$(ask 198.51.100.3)
[ -z "$got" ] || fail "the address the rules refuse answered: '$got'"
# A name: looked up by the engine through the tunnel, over HTTPS at
# 1.1.1.1, and reached through the tunnel.
got=$(adb shell su shell sh -c "'printf \"HEAD / HTTP/1.0\r\nHost: example.com\r\n\r\n\" | nc -w 15 example.com 80 2>/dev/null | head -n 1'" | tr -d '\r')
case "$got" in
HTTP/1.*) echo "example.com answered: $got" ;;
*) fail "a name was not reached through the tunnel: '$got'" ;;
esac

say "the screen finds the engine"
adb shell am start -n "$PKG/.MainActivity" > /dev/null
for _ in $(seq 1 30); do
	adb logcat -d -s flutter:V 2>/dev/null | grep -q "novra: ready" && break
	sleep 2
done
adb logcat -d -s flutter:V | grep "novra: ready" | tail -n 1 | grep -q "1 profiles, connected" || fail "the screen did not find the engine connected: $(adb logcat -d -s flutter:V | grep novra: | tail -n 2)"
adb logcat -d -s flutter:V | grep "novra: ready" | tail -n 1

say "disconnecting"
adb shell am start-service -n "$PKG/.NovraVpnService" -a "$PKG.DISCONNECT" > /dev/null
for _ in $(seq 1 20); do
	[ "$(ask 198.51.100.3)" = "novra-e2e-page" ] && break
	sleep 1
done
[ "$(ask 198.51.100.3)" = "novra-e2e-page" ] || fail "after disconnecting the phone's traffic is not its own again"
adb shell pidof "$PKG" > /dev/null || fail "the app is gone"
if adb logcat -d -s AndroidRuntime:E | grep -q "$PKG"; then
	fail "the app crashed: $(adb logcat -d -s AndroidRuntime:E | tail -n 20)"
fi
say "all of it worked"

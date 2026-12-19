#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Novra for macOS or Windows, installed from what a release ships and
# driven as its user drives it. Run on the system it is for (Windows in Git
# Bash, as an administrator; macOS as a user who may use sudo), with Go,
# Flutter and curl:
#
#   scripts/desktop-e2e.sh dist/Novra-macos-universal.dmg
#   scripts/desktop-e2e.sh dist/Novra-windows-x64-setup.exe
#
# What it does:
#
#   - installs it: the app goes where an installer puts it, and the engine
#     becomes the system's service (on macOS as the app does it, novrad
#     install as root);
#   - checks that the engine answers this user, with the command line;
#   - runs a real novra-server on this machine and adds its profile, with
#     rules that refuse one destination;
#   - runs the app from source (integration_test/desktop_test.dart): in the
#     VPN mode the refused destination is out of reach while it is
#     connected, so applications' traffic goes into the tunnel device; in
#     the proxy mode the system's proxy points at the engine while it is
#     connected, and is as it was after;
#   - starts the installed app, which has to stay up;
#   - takes it off again: the service goes.
set -euo pipefail

PKG=$(cd "$(dirname "${1:?the .dmg or the installer to test}")" && pwd)/$(basename "$1")
HERE=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
pids=()

case "$(uname -s)" in
Darwin) system=macos exe= ;;
MINGW* | MSYS*) system=windows exe=.exe ;;
*)
	echo "for macOS or Windows" >&2
	exit 2
	;;
esac

say() { echo "== $*"; }
fail() {
	echo "FAILED: $*" >&2
	exit 1
}

finish() {
	status=$?
	if [ "$status" -ne 0 ]; then
		echo "--- the engine ---"
		if [ $system = macos ]; then
			sudo tail -n 80 /Library/Logs/Novra/novrad.log || true
		else
			tail -n 80 /c/ProgramData/Novra/novrad.log || true
		fi
		echo "--- novra-server ---"
		tail -n 30 "$WORK/server.log" 2> /dev/null || true
	fi
	for pid in "${pids[@]}"; do kill "$pid" 2> /dev/null || true; done
	exit "$status"
}
trap finish EXIT

say "installed from $(basename "$PKG")"
if [ $system = macos ]; then
	app=/Applications/Novra.app
	hdiutil attach -quiet -nobrowse -mountpoint "$WORK/dmg" "$PKG"
	sudo rm -rf "$app"
	cp -R "$WORK/dmg/Novra.app" /Applications/
	hdiutil detach -quiet "$WORK/dmg"
	codesign --verify --deep --strict "$app" || fail "the app's signature does not hold"
	engine="$app/Contents/MacOS/novrad"
	lipo -info "$engine" | grep -q arm64 || fail "the engine is not for Apple processors"
	lipo -info "$engine" | grep -q x86_64 || fail "the engine is not for Intel processors"
	# What the app does on its first start, with the user's password.
	sudo "$engine" install
	sudo launchctl print system/app.iprodev.novrad > /dev/null || fail "launchd does not have the engine"
else
	app="/c/Program Files/Novra"
	"$PKG" //VERYSILENT //SUPPRESSMSGBOXES //NORESTART //SP-
	[ -f "$app/Novra.exe" ] || fail "the installer put no Novra.exe in $app"
	for file in wintun.dll vcruntime140.dll msvcp140.dll; do
		[ -f "$app/$file" ] || fail "the installer put no $file in $app"
	done
	sc query Novra | grep -q RUNNING || fail "the service Novra is not running"
	engine="$app/novrad.exe"
fi
"$engine" version

say "the command line and the server, built here"
(cd "$HERE" && go build -o "$WORK/" github.com/iprodev/novracore/cmd/novra github.com/iprodev/novraserver/cmd/novra-server)
novra="$WORK/novra$exe"
for _ in $(seq 1 40); do
	"$novra" status > /dev/null 2>&1 && break
	sleep 0.5
done
"$novra" status || fail "the system's engine does not answer this user"

"$WORK/novra-server$exe" keygen -key "$WORK/key" > /dev/null
"$WORK/novra-server$exe" run -zone t.example -key "$WORK/key" -listen 127.0.0.1:5399 -allow-private > "$WORK/server.log" 2>&1 &
pids+=($!)
link=$("$WORK/novra-server$exe" link -zone t.example -key "$WORK/key" -resolver 127.0.0.1:5399 -name CI)
"$novra" profile add "$link"
# The check that a way carries asks the server's own port: on this machine
# the server's own traffic to the internet would go into the device.
"$novra" settings set health.targets 127.0.0.1:5399
# 1.0.0.1 answers http with a redirect; the rules refuse it.
"$novra" settings set routing.rules '[{"ip":["1.0.0.1"],"action":"block"}]'

say "the app from source, in both modes"
# Two scripts the test runs: what the refused destination answers, and
# "on" while the system's web proxy is on and points at the app's.
if [ $system = macos ]; then
	ask="$WORK/ask.sh" proxy="$WORK/proxy.sh"
	cat > "$ask" << 'SCRIPT'
curl -s -o /dev/null -w '%{http_code}' -m 8 --noproxy '*' http://1.0.0.1/
SCRIPT
	cat > "$proxy" << 'SCRIPT'
[ "$(scutil --proxy | grep -cE 'HTTPEnable : 1|HTTPPort : 10809')" = 2 ] && echo on || echo off
SCRIPT
else
	cat > "$WORK/ask.ps1" << 'SCRIPT'
curl.exe -s -o NUL -w '%{http_code}' -m 8 --noproxy '*' http://1.0.0.1/
SCRIPT
	cat > "$WORK/proxy.ps1" << 'SCRIPT'
$s = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
if ($s.ProxyEnable -eq 1 -and "$($s.ProxyServer)" -like '*10809*') { 'on' } else { 'off' }
SCRIPT
	ask=$(cygpath -w "$WORK/ask.ps1") proxy=$(cygpath -w "$WORK/proxy.ps1")
fi
(
	cd "$HERE/app"
	flutter test integration_test/desktop_test.dart -d $system \
		--dart-define=NOVRA_E2E_ASK="$ask" --dart-define=NOVRA_E2E_PROXY="$proxy"
)

say "the installed app starts and stays up"
if [ $system = macos ]; then
	open -a "$app"
	sleep 10
	pgrep -x Novra > /dev/null || fail "the installed app did not stay up"
	pkill -x Novra || true
else
	"$app/Novra.exe" &
	sleep 10
	tasklist //FI "IMAGENAME eq Novra.exe" | grep -qi novra.exe || fail "the installed app did not stay up"
	taskkill //IM Novra.exe //F > /dev/null || true
fi

say "taken off"
if [ $system = macos ]; then
	sudo "$engine" uninstall
	if sudo launchctl print system/app.iprodev.novrad > /dev/null 2>&1; then fail "the engine outlived its uninstall"; fi
else
	"$app/unins000.exe" //VERYSILENT //SUPPRESSMSGBOXES //NORESTART
	for _ in $(seq 1 30); do
		sc query Novra > /dev/null 2>&1 || break
		sleep 1
	done
	if sc query Novra > /dev/null 2>&1; then fail "the service outlived the uninstaller"; fi
fi
say "done"

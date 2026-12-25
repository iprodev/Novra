#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Novra for Linux, installed from its package and driven as its user
# drives it. Run as a user who may use sudo, on a machine with a display
# server or xvfb-run, Go, and Flutter with what it needs to build for
# Linux:
#
#   scripts/linux-e2e.sh dist/novra-linux-amd64.deb
#
# With NOVRA_E2E_APP=0 the app is not run from source, and Flutter is not
# needed: the rest is done, the packaged app included.
#
# What it does:
#
#   - installs the package with sudo, which lets this user in (the group
#     novra) and starts the engine as the system's service;
#   - moves the service into a network of its own, "client", whose way
#     out is a network "inet" with a real novra-server and a destination
#     that refuses whatever does not come from the server: as behind a
#     censor, and so that the tunnel takes nothing of this machine's own
#     traffic;
#   - adds the server's profile with the command line, as this user;
#   - runs the app from source (integration_test/linux_test.dart): it
#     connects, the destination answers "client" through the tunnel, the
#     screen shows what was carried, it disconnects, and the destination
#     is out of reach again;
#   - starts the packaged app, which has to find the engine;
#   - removes the package: the service, its routing and the files go,
#     the profiles stay until the package is purged.
set -euo pipefail

DEB=$(realpath "${1:?the .deb to test}")
HERE=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
# Not of 198.18.0.0/15: an address there is one another VPN made up, which the
# engine refuses where no site is named.
ORIGIN=203.0.113.80
pids=()
systemd=false
[ -d /run/systemd/system ] && systemd=true

say() { echo "== $*"; }
fail() {
	echo "FAILED: $*" >&2
	exit 1
}

finish() {
	status=$?
	if [ "$status" -ne 0 ]; then
		echo "--- the engine ---"
		if $systemd; then
			sudo journalctl -u novrad --no-pager -n 80 || true
		else
			tail -n 80 "$WORK/novrad.log" || true
		fi
		echo "--- the engine says ---"
		novra status 2>&1 || true
		tail -n 40 "$WORK/engine.log" 2> /dev/null || true
		echo "--- the network client ---"
		sudo ip netns exec client sh -c 'ip -br addr; ip rule; ip route' 2> /dev/null || true
		echo "--- novra-server ---"
		tail -n 30 "$WORK/server.log" 2> /dev/null || true
	fi
	for pid in "${pids[@]}"; do sudo kill "$pid" 2> /dev/null || true; done
	if $systemd; then
		sudo rm -rf /etc/systemd/system/novrad.service.d
		sudo systemctl daemon-reload || true
	fi
	sudo ip netns del client 2> /dev/null || true
	sudo ip netns del inet 2> /dev/null || true
	exit "$status"
}
trap finish EXIT

# What the destination answers to the network client, or nothing.
ask="sudo -n ip netns exec client curl -s -m 10 http://$ORIGIN:8080/"
asked() { sh -c "$ask" || true; }

say "the networks: client, and inet with the server and the destination"
sudo ip netns add client
sudo ip netns add inet
sudo ip link add vc0 type veth peer name vc1
sudo ip link set vc0 netns client
sudo ip link set vc1 netns inet
sudo ip netns exec client sh -c "ip link set lo up; ip link set vc0 up; ip addr add 10.99.0.2/24 dev vc0; ip route add default via 10.99.0.1"
sudo ip netns exec inet sh -c "ip link set lo up; ip link set vc1 up; ip addr add 10.99.0.1/24 dev vc1; ip addr add $ORIGIN/32 dev lo"
# What the client sends to the destination itself is dropped: only what
# comes from the server reaches it.
sudo ip netns exec inet iptables -A INPUT -s 10.99.0.2 -d "$ORIGIN" -j DROP

(cd "$HERE" && go build -o "$WORK/" github.com/iprodev/novraserver/cmd/novra-server)
"$WORK/novra-server" version
"$WORK/novra-server" keygen -key "$WORK/key" > /dev/null
mkdir "$WORK/www" && echo "novra-linux-page" > "$WORK/www/index.html"
(cd "$WORK/www" && exec sudo ip netns exec inet python3 -m http.server 8080 --bind "$ORIGIN") > /dev/null 2>&1 &
pids+=($!)
# shellcheck disable=SC2024 # the logs are this user's files
sudo ip netns exec inet "$WORK/novra-server" run -zone t.example -key "$WORK/key" -listen 10.99.0.1:53 -allow-private > "$WORK/server.log" 2>&1 &
pids+=($!)
link=$("$WORK/novra-server" link -zone t.example -key "$WORK/key" -resolver 10.99.0.1:53 -name CI)
sleep 1
[ -z "$(asked)" ] || fail "the client reaches the destination without the tunnel"

say "installing the package"
# shellcheck disable=SC2024
sudo apt-get install -y -qq "$DEB" > "$WORK/apt.log" 2>&1 || {
	cat "$WORK/apt.log"
	fail "the package did not install"
}
me=$(id -un)
if [ "$(id -u)" != 0 ]; then
	getent group novra | grep -qw "$me" || fail "installing did not let $me in: $(getent group novra)"
fi
for path in /usr/bin/novra /usr/bin/novrad /usr/bin/novra-app /usr/lib/systemd/system/novrad.service; do
	[ -e "$path" ] || fail "the package did not put $path"
done
novrad version

say "the engine as the system's service, in the network client"
if $systemd; then
	systemctl is-active --quiet novrad || fail "the service did not start: $(systemctl status novrad --no-pager || true)"
	sudo mkdir -p /etc/systemd/system/novrad.service.d
	printf '[Service]\nNetworkNamespacePath=/run/netns/client\n' | sudo tee /etc/systemd/system/novrad.service.d/netns.conf > /dev/null
	sudo systemctl daemon-reload
	sudo systemctl restart novrad
else
	# shellcheck disable=SC2024
	sudo ip netns exec client /usr/bin/novrad -dir /var/lib/novra -socket /run/novra/novrad.sock -socket-group novra > "$WORK/novrad.log" 2>&1 &
	pids+=($!)
fi
for _ in $(seq 1 50); do
	novra status > /dev/null 2>&1 && break
	sleep 0.2
done
# This user, let in by the user database: this shell was started before.
novra status | grep -q '^idle' || fail "this user is not answered by the engine: $(novra status 2>&1 || true)"
# Root names what the engine checks the tunnel with; this user may not
# name files, which is checked here too.
sudo novra settings set health.targets "$ORIGIN:8080"
if [ "$(id -u)" != 0 ]; then
	said=$(novra settings set routing.lists '{"x":"/etc/shadow"}' 2>&1 || true)
	grep -q "only its own user or root may name them" <<< "$said" || fail "this user named a file for the engine to read: $said"
fi
id=$(novra profile add "$link")
novra settings set connect_on_start "$id"
novra profile list

if [ "${NOVRA_E2E_APP:-1}" != 0 ]; then
	say "the app, driven as its user drives it"
	mkdir -p "$HOME/.config/novra-app"
	echo '{"language": "en"}' > "$HOME/.config/novra-app/prefs.json"
	# What the engine does meanwhile, as the command line follows it.
	novra log > "$WORK/engine.log" 2>&1 &
	pids+=($!)
	(
		cd "$HERE/app"
		flutter pub get > /dev/null
		xvfb-run -a dbus-run-session -- flutter test integration_test/linux_test.dart -d linux \
			--dart-define=NOVRA_E2E_ASK="$ask"
	)
	novra status | grep -q '^idle' || fail "the engine is not idle after the app disconnected: $(novra status)"
	[ -z "$(sudo ip netns exec client ip rule | grep -E '^1094[0-4]:' || true)" ] || fail "the tunnel's routing stayed after disconnecting"
fi

say "the packaged app finds the engine"
xvfb-run -a dbus-run-session -- timeout 30 /usr/lib/novra/novra-app > "$WORK/app.log" 2>&1 || true
grep "novra: ready" "$WORK/app.log" || {
	cat "$WORK/app.log"
	fail "the packaged app did not find the engine"
}

say "connected and removed: the routing goes with the service"
novra up "$id"
[ "$(asked)" = "novra-linux-page" ] || fail "connected from the command line, the destination is not reached"
if $systemd; then
	sudo apt-get remove -y -qq novra > /dev/null
	systemctl is-active --quiet novrad && fail "the service still runs after the package was removed"
	[ -z "$(sudo ip netns exec client ip rule | grep -E '^1094[0-4]:' || true)" ] || fail "the tunnel's routing stayed after the package was removed"
	[ -z "$(asked)" ] || fail "removed, the destination is still reached"
	[ ! -e /usr/bin/novrad ] || fail "removed, /usr/bin/novrad is still there"
	sudo test -e /var/lib/novra/settings.json || fail "removed, the settings went too"
	sudo apt-get purge -y -qq novra > /dev/null
	sudo test ! -e /var/lib/novra || fail "purged, /var/lib/novra is still there"
fi
say "all well"

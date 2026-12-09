#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# After the files are in place, on installing and on upgrading, for .deb
# and .rpm alike.
set -e

# The group whose members may drive the engine.
if command -v systemd-sysusers > /dev/null 2>&1; then
	systemd-sysusers novra.conf
elif ! getent group novra > /dev/null; then
	groupadd -r novra
fi

# Whoever installed it is let in: sudo and pkexec leave who they were.
user=${SUDO_USER:-}
if [ -z "$user" ] && [ -n "${PKEXEC_UID:-}" ]; then
	user=$(getent passwd "$PKEXEC_UID" | cut -d: -f1)
fi
if [ -n "$user" ] && [ "$user" != root ] && getent passwd "$user" > /dev/null; then
	usermod -aG novra "$user" || true
fi

# The first time: the engine takes the whole system through the tunnel,
# as the app does on a phone, and offers no proxy beside it. What was set
# since is kept.
if [ ! -e /var/lib/novra/settings.json ]; then
	install -d -m 0700 /var/lib/novra
	/usr/bin/novra settings set -dir /var/lib/novra tun.enabled true > /dev/null
	/usr/bin/novra settings set -dir /var/lib/novra socks5.listen off > /dev/null
fi

if [ -d /run/systemd/system ]; then
	systemctl daemon-reload || true
	systemctl enable novrad.service > /dev/null 2>&1 || true
	# Started, or started again with the program just installed.
	systemctl restart novrad.service || true
fi
if command -v update-desktop-database > /dev/null 2>&1; then
	update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache > /dev/null 2>&1; then
	gtk-update-icon-cache -q -t /usr/share/icons/hicolor || true
fi
exit 0

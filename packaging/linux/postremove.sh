#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# After the files went. The profiles and settings in /var/lib/novra are
# kept, unless a .deb is purged. The group is kept: its members are the
# administrator's choice.
set -e
if [ -d /run/systemd/system ]; then
	systemctl daemon-reload || true
fi
if [ "${1:-}" = purge ]; then
	rm -rf /var/lib/novra
fi
exit 0

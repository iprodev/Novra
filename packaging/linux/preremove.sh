#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Before the files go: on removal the engine is stopped, which takes the
# tunnel and its routing down. An upgrade leaves it to postinstall.sh.
# .deb says "remove" (or "upgrade"); .rpm says 0 (or 1).
set -e
case "${1:-}" in
remove | 0)
	if [ -d /run/systemd/system ]; then
		systemctl disable --now novrad.service > /dev/null 2>&1 || true
	fi
	;;
esac
exit 0

#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Puts the Flutter SDK the app is built with into $HOME/flutter: one
# version, checked against its checksum, the same in CI and for releases.
# Print the directory to add to PATH.
set -eu

VERSION=3.50.2
SHA256=7a625ddf6a3370342e36e9a8b81092150f02455457ba81a17286e1ad0fd71462

dest="${FLUTTER_HOME:-$HOME/flutter}"
if [ ! -x "$dest/bin/flutter" ]; then
	archive=$(mktemp)
	curl -fsSL -o "$archive" "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${VERSION}-stable.tar.xz"
	echo "$SHA256  $archive" | sha256sum -c - >&2
	mkdir -p "$(dirname "$dest")"
	tar -xf "$archive" -C "$(dirname "$dest")"
	rm -f "$archive"
fi
"$dest/bin/flutter" config --no-analytics >/dev/null 2>&1 || true
echo "$dest/bin"

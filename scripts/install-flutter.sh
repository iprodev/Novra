#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Puts the Flutter SDK the app is built with into $HOME/flutter: one
# version, checked against its checksum, the same in CI and for releases.
# Print the directory to add to PATH.
#
# Flutter publishes its archive for x86-64 machines only. On a 64-bit ARM
# machine the SDK is taken from Flutter's repository at that version's tag,
# and the tag has to be the commit the version is (app/.metadata says it);
# Flutter then fetches what it needs for the machine itself.
set -eu

VERSION=3.50.2
SHA256=7a625ddf6a3370342e36e9a8b81092150f02455457ba81a17286e1ad0fd71462
REVISION=7ba05ddf9b7af365a5d690bd7c42718d74a17a75

dest="${FLUTTER_HOME:-$HOME/flutter}"
if [ ! -x "$dest/bin/flutter" ]; then
	mkdir -p "$(dirname "$dest")"
	case "$(uname -m)" in
	x86_64)
		archive=$(mktemp)
		curl -fsSL -o "$archive" "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${VERSION}-stable.tar.xz"
		echo "$SHA256  $archive" | sha256sum -c - >&2
		tar -xf "$archive" -C "$(dirname "$dest")"
		rm -f "$archive"
		;;
	aarch64 | arm64)
		git clone -q --depth 1 --branch "$VERSION" https://github.com/flutter/flutter.git "$dest" >&2
		at=$(git -C "$dest" rev-parse HEAD)
		if [ "$at" != "$REVISION" ]; then
			echo "Flutter's tag $VERSION is $at, not $REVISION" >&2
			exit 1
		fi
		;;
	*)
		echo "no Flutter for this machine: $(uname -m)" >&2
		exit 1
		;;
	esac
fi
"$dest/bin/flutter" config --no-analytics >/dev/null 2>&1 || true
# The first run fetches the rest of the SDK; its words are not the PATH.
"$dest/bin/flutter" --version >&2
echo "$dest/bin"

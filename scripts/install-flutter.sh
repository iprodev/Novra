#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Puts the Flutter SDK the app is built with into $HOME/flutter: one
# version, checked against its checksum, the same in CI and for releases.
# Print the directory to add to PATH.
#
# For Linux Flutter publishes its archive for x86-64 machines only. On a
# 64-bit ARM Linux the SDK is taken from Flutter's repository at that version's tag,
# and the tag has to be the commit the version is (app/.metadata says it);
# Flutter then fetches what it needs for the machine itself. macOS (Intel
# and Apple) and Windows (in Git Bash) have archives of their own.
set -eu

VERSION=3.50.2
SHA256=7a625ddf6a3370342e36e9a8b81092150f02455457ba81a17286e1ad0fd71462
REVISION=7ba05ddf9b7af365a5d690bd7c42718d74a17a75
# The archives for macOS and Windows, of the same version.
MACOS_X64_SHA256=8f88d13c530affd56b358f0ca81468e44c58c9ce74bfc5c1e691766a994227cb
MACOS_ARM64_SHA256=b68ccf5b6632f71ab0c8c7071e9e5017880933a311c164a51c7d03719f7d9578
WINDOWS_SHA256=66e36808bef44e7eea605e13cb18e809ff6529d4fbda8bb330a0a1e6603775e8
BASE=https://storage.googleapis.com/flutter_infra_release/releases/stable

# The kind of processor Windows runs on: NOVRA_WINDOWS_ARCH if said, else
# the system's own word for it (Git's shell may run as an Intel/AMD program
# on an Arm machine, where its PROCESSOR_ARCHITECTURE says AMD64).
windows_arch() {
	case "${NOVRA_WINDOWS_ARCH:-}" in
	x64 | arm64)
		echo "$NOVRA_WINDOWS_ARCH"
		return
		;;
	esac
	case $(reg query 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' //v PROCESSOR_ARCHITECTURE 2> /dev/null) in
	*ARM64*) echo arm64 ;;
	*) echo x64 ;;
	esac
}

# fetch_zip URL SHA256: Flutter's archive for this system, checked, and
# unpacked beside where it goes.
fetch_zip() {
	archive=$(mktemp)
	curl -fsSL -o "$archive" "$1"
	got=$(shasum -a 256 "$archive" 2> /dev/null || sha256sum "$archive")
	[ "${got%% *}" = "$2" ] || {
		echo "$1: sha256 ${got%% *}, not $2" >&2
		exit 1
	}
	if command -v unzip > /dev/null; then
		unzip -q "$archive" -d "$(dirname "$dest")"
	else
		(cd "$(dirname "$dest")" && python -m zipfile -e "$archive" .)
	fi
	rm -f "$archive"
}

dest="${FLUTTER_HOME:-$HOME/flutter}"
if [ ! -x "$dest/bin/flutter" ]; then
	mkdir -p "$(dirname "$dest")"
	case "$(uname -s)-$(uname -m)" in
	Darwin-x86_64)
		fetch_zip "$BASE/macos/flutter_macos_${VERSION}-stable.zip" "$MACOS_X64_SHA256" >&2
		;;
	Darwin-arm64)
		fetch_zip "$BASE/macos/flutter_macos_arm64_${VERSION}-stable.zip" "$MACOS_ARM64_SHA256" >&2
		;;
	MINGW* | MSYS*)
		if [ "$(windows_arch)" = arm64 ]; then
			# Flutter's archive for Windows is for Intel/AMD: on Arm, its
			# repository at the version's tag, which fetches the Dart for Arm.
			git -c core.longpaths=true clone -q --depth 1 --branch "$VERSION" https://github.com/flutter/flutter.git "$dest" >&2
			at=$(git -C "$dest" rev-parse HEAD)
			if [ "$at" != "$REVISION" ]; then
				echo "Flutter's tag $VERSION is $at, not $REVISION" >&2
				exit 1
			fi
		else
			fetch_zip "$BASE/windows/flutter_windows_${VERSION}-stable.zip" "$WINDOWS_SHA256" >&2
		fi
		;;
	*-x86_64)
		archive=$(mktemp)
		curl -fsSL -o "$archive" "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${VERSION}-stable.tar.xz"
		echo "$SHA256  $archive" | sha256sum -c - >&2
		tar -xf "$archive" -C "$(dirname "$dest")"
		rm -f "$archive"
		;;
	*-aarch64 | *-arm64)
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

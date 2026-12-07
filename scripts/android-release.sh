#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Builds the Android app for a release and puts its APKs in dist/ under
# the names a release carries. CI runs it for every change, with a version
# of its own, so that a release does nothing that was not tried before.
#
#   scripts/android-release.sh v1.2.3 [NOTE]
#
# The app is signed with the project's key when NOVRA_KEYSTORE_BASE64 holds
# the keystore (in base64), with NOVRA_KEYSTORE_PASSWORD, NOVRA_KEY_ALIAS
# and NOVRA_KEY_PASSWORD beside it; otherwise with a key made for this
# build alone. NOTE, a file, is given a sentence that says which.
set -euo pipefail

TAG=${1:?the version, as v1.2.3}
NOTE=${2:-/dev/null}
cd "$(dirname "$0")/.."

# The app's version is the release's; its number, which a phone compares
# to tell an update from a downgrade, is made of it.
version="${TAG#v}"
version="${version%%[-+]*}"
if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
	echo "not a version: $TAG" >&2
	exit 1
fi
IFS=. read -r major minor patch <<<"$version"
number=$((major * 10000 + minor * 100 + patch))
if [ "$number" -lt 1 ]; then
	echo "a version above v0.0.0 is needed: $TAG" >&2
	exit 1
fi

keystore=
trap '[ -z "$keystore" ] || rm -f "$keystore"' EXIT
if [ -n "${NOVRA_KEYSTORE_BASE64:-}" ]; then
	keystore=$(mktemp)
	printf '%s' "$NOVRA_KEYSTORE_BASE64" | base64 -d > "$keystore"
	export NOVRA_KEYSTORE="$keystore"
	echo "The APKs are signed with the project's key: they install over earlier releases signed with it." > "$NOTE"
else
	echo "The APKs are signed with a key made for this build alone, because the repository has no signing key yet: to install one over an earlier release, uninstall that one first (its profiles go with it)." > "$NOTE"
fi

make android-apk VERSION="$TAG" DATE="$(git log -1 --format=%cI)" APP_VERSION="$version" APP_BUILD="$number"

mkdir -p dist
for abi in arm64-v8a armeabi-v7a x86_64; do
	apk="dist/Novra-$abi.apk"
	cp "app/build/app/outputs/flutter-apk/app-$abi-release.apk" "$apk"
	# An app without its engine, or without its screens, is not one.
	for part in "lib/$abi/libgojni.so" "lib/$abi/libflutter.so" "lib/$abi/libapp.so" classes.dex; do
		unzip -l "$apk" "$part" > /dev/null || {
			echo "$apk has no $part" >&2
			exit 1
		}
	done
	ls -l "$apk"
done

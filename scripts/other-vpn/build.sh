#!/bin/bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Builds the other VPN of scripts/android-e2e.sh with the Android SDK's own
# tools: scripts/other-vpn/build.sh OUT.apk
set -euo pipefail

out=$(realpath -m "${1:?where to put the APK}")
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
tools=$(ls -d "$ANDROID_HOME"/build-tools/*/ | grep -E '/[0-9.]+/$' | sort -V | tail -n 1)
platform=$(ls -d "$ANDROID_HOME"/platforms/android-[0-9]*/ | grep -E 'android-[0-9]+/$' | sort -V | tail -n 1)android.jar

mkdir "$work/classes"
javac -nowarn --release 8 -cp "$platform" -d "$work/classes" "$here"/src/test/other/vpn/*.java 2>&1 | grep -v "^warning\|^Note\|^[0-9]* warning" || true
"$tools/d8" --release --min-api 24 --lib "$platform" --output "$work" $(find "$work/classes" -name '*.class')
"$tools/aapt2" link -o "$work/other.apk" -I "$platform" --manifest "$here/AndroidManifest.xml"
(cd "$work" && zip -q other.apk classes.dex)
"$tools/zipalign" -f 4 "$work/other.apk" "$work/aligned.apk"
keytool -genkeypair -keystore "$work/key" -storepass android -keypass android -alias key -keyalg EC -dname CN=test -validity 2 > /dev/null 2>&1
"$tools/apksigner" sign --ks "$work/key" --ks-pass pass:android --out "$out" "$work/aligned.apk"
echo "$out"

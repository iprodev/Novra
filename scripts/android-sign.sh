#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Signs APKs with the project's key, in the place of the key made for the
# build that made them (scripts/android-release.sh). A release takes the
# APKs that were built and tested before and does this to them alone:
# nothing in them changes but who signed them, and that is checked.
#
#   scripts/android-sign.sh dist/Novra-*.apk
#
# The project's key is given as NOVRA_KEYSTORE_BASE64 (the keystore, in
# base64), NOVRA_KEYSTORE_PASSWORD and NOVRA_KEY_PASSWORD, and has to be the
# one app/android/release-cert.sha256 names. The key is called "novra" in its
# keystore unless NOVRA_KEY_ALIAS says otherwise.
set -euo pipefail

fail() {
	echo "$*" >&2
	exit 1
}

[ $# -gt 0 ] || fail "which APKs?"
here=$(cd "$(dirname "$0")/.." && pwd)
project=$(tr -d '[:space:]' < "$here/app/android/release-cert.sha256")
tools=$(find "${ANDROID_HOME:?the Android SDK}/build-tools" -mindepth 1 -maxdepth 1 | sort -V | tail -n 1)
keytool=$(command -v keytool || echo "${JAVA_HOME:-}/bin/keytool")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

[ -n "${NOVRA_KEYSTORE_BASE64:-}" ] || fail "the project's key is not there: the repository needs the secrets NOVRA_KEYSTORE_BASE64, NOVRA_KEYSTORE_PASSWORD and NOVRA_KEY_PASSWORD (docs/android.md)"
export NOVRA_KEYSTORE_PASSWORD NOVRA_KEY_PASSWORD
alias=${NOVRA_KEY_ALIAS:-novra}
printf '%s' "$NOVRA_KEYSTORE_BASE64" | base64 -d > "$work/key" 2> /dev/null || fail "NOVRA_KEYSTORE_BASE64 is not base64: it has to be the keystore file, whole, as base64 writes it"
unset NOVRA_KEYSTORE_BASE64

# The certificate of the key that is to sign: what an APK names its signer by.
"$keytool" -exportcert -keystore "$work/key" -storepass:env NOVRA_KEYSTORE_PASSWORD \
	-alias "$alias" -file "$work/cert.der" > "$work/keytool.log" 2>&1 ||
	fail "the keystore does not open with NOVRA_KEYSTORE_PASSWORD, or holds no key called '$alias'"
signer=$(sha256sum < "$work/cert.der" | cut -d' ' -f1)
[ "$signer" = "$project" ] || fail "the key that was given is not the project's: its certificate is $signer, and app/android/release-cert.sha256 names $project"

# held lists what an APK holds: the name, size and checksum of each file.
held() {
	unzip -lv "$1" | awk '$7 ~ /^[0-9a-f]{8}$/ { print $1, $2, $3, $7, $8 }'
}

for apk in "$@"; do
	held "$apk" > "$work/before"
	[ -s "$work/before" ] || fail "$apk holds nothing that can be listed"
	# Scheme v2 alone, as Gradle signs an app for Android 7 and later.
	"$tools/apksigner" sign --ks "$work/key" --ks-key-alias "$alias" \
		--ks-pass env:NOVRA_KEYSTORE_PASSWORD --key-pass env:NOVRA_KEY_PASSWORD \
		--v1-signing-enabled false --v2-signing-enabled true --v3-signing-enabled false --v4-signing-enabled false \
		--in "$apk" --out "$work/signed.apk"
	held "$work/signed.apk" | cmp -s - "$work/before" || fail "$apk: signing it changed what it holds"
	"$tools/zipalign" -c 4 "$work/signed.apk" || fail "$apk: signed, its files are not aligned as Android wants them"
	"$tools/apksigner" verify "$work/signed.apk" || fail "$apk: its signature does not hold"
	by=$("$here/scripts/apk-signer.py" "$work/signed.apk")
	[ "$by" = "$project" ] || fail "$apk says it was signed by '$by', not by the project's key ($project)"
	mv "$work/signed.apk" "$apk"
	echo "$apk: signed by $by"
done

#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Builds the Android app for a release and puts its APKs in dist/ under
# the names a release carries. The app's own workflow runs it for every
# change, with the version in VERSION, and a release takes the APKs it
# made and tested.
#
#   scripts/android-release.sh v1.2.3
#
# They are signed with a key made here, for this build alone: they install,
# but not over the released app, nor the released app over them. A release
# signs them with the project's key in its place (scripts/android-sign.sh),
# which no build is given. Each APK's signature is checked and the APK is
# asked who signed it, and the answer has to be the key made here.
set -euo pipefail

TAG=${1:?the version, as v1.2.3}
cd "$(dirname "$0")/.."

fail() {
	echo "$*" >&2
	exit 1
}

# The app's version is the release's; its number, which a phone compares
# to tell an update from a downgrade, is made of it.
version="${TAG#v}"
version="${version%%[-+]*}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "not a version: $TAG"
IFS=. read -r major minor patch <<<"$version"
number=$((major * 10000 + minor * 100 + patch))
[ "$number" -ge 1 ] || fail "a version above v0.0.0 is needed: $TAG"

keytool=$(command -v keytool || echo "${JAVA_HOME:-}/bin/keytool")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export NOVRA_KEYSTORE="$work/key.p12"
NOVRA_KEYSTORE_PASSWORD=$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')
NOVRA_KEY_PASSWORD=$NOVRA_KEYSTORE_PASSWORD
NOVRA_KEY_ALIAS=build
export NOVRA_KEYSTORE_PASSWORD NOVRA_KEY_PASSWORD NOVRA_KEY_ALIAS
"$keytool" -genkeypair -keystore "$NOVRA_KEYSTORE" -storetype PKCS12 -alias "$NOVRA_KEY_ALIAS" \
	-keyalg RSA -keysize 2048 -validity 30 -dname "CN=Novra build" \
	-storepass:env NOVRA_KEYSTORE_PASSWORD -keypass:env NOVRA_KEY_PASSWORD > "$work/keytool.log" 2>&1 || {
	cat "$work/keytool.log" >&2
	fail "a key for this build could not be made"
}

# The key's certificate: what an APK names its signer by.
"$keytool" -exportcert -keystore "$NOVRA_KEYSTORE" -storepass:env NOVRA_KEYSTORE_PASSWORD \
	-alias "$NOVRA_KEY_ALIAS" -file "$work/cert.der" > "$work/keytool.log" 2>&1 || fail "the key made for this build cannot be read"
signer=$(sha256sum < "$work/cert.der" | cut -d' ' -f1)
echo "signing with a key made for this build ($signer)"

make android-apk APP_VERSION="$version" APP_BUILD="$number"

tools=$(ls -d "${ANDROID_HOME:?the Android SDK}"/build-tools/*/ | sort -V | tail -n 1)
mkdir -p dist
for abi in arm64-v8a armeabi-v7a x86_64; do
	apk="dist/Novra-$abi.apk"
	cp "app/build/app/outputs/flutter-apk/app-$abi-release.apk" "$apk"
	# An app without its engine, or without its screens, is not one.
	for part in "lib/$abi/libgojni.so" "lib/$abi/libflutter.so" "lib/$abi/libapp.so" classes.dex; do
		unzip -l "$apk" "$part" > /dev/null || fail "$apk has no $part"
	done
	# The signature holds, and the one signer the APK names is that key.
	"${tools}apksigner" verify "$apk" || fail "$apk: its signature does not hold"
	by=$(scripts/apk-signer.py "$apk")
	[ "$by" = "$signer" ] || fail "$apk says it was signed by '$by', not by the key it was to be signed with ($signer)"
	ls -l "$apk"
done

# The universal APK, for every processor in one: built after the others,
# which are already in dist/.
make android-apk-universal APP_VERSION="$version" APP_BUILD="$number"
apk=dist/Novra-universal.apk
cp app/build/app/outputs/flutter-apk/app-release.apk "$apk"
for abi in arm64-v8a armeabi-v7a x86_64; do
	for part in "lib/$abi/libgojni.so" "lib/$abi/libflutter.so" "lib/$abi/libapp.so"; do
		unzip -l "$apk" "$part" > /dev/null || fail "$apk has no $part"
	done
done
unzip -l "$apk" classes.dex > /dev/null || fail "$apk has no classes.dex"
"${tools}apksigner" verify "$apk" || fail "$apk: its signature does not hold"
by=$(scripts/apk-signer.py "$apk")
[ "$by" = "$signer" ] || fail "$apk says it was signed by '$by', not by the key it was to be signed with ($signer)"
ls -l "$apk"
echo "each APK is signed by $signer"

#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Builds the Android app for a release and puts its APKs in dist/ under
# the names a release carries. The app's own workflow runs it for every
# change, with a version of its own, so that a release does nothing that
# was not tried before.
#
#   scripts/android-release.sh v1.2.3 [NOTE]
#
# NOVRA_SIGNING says which key signs:
#
#   test             a key made here, for this build alone (the default)
#   project          the project's key, which has to be given and has to
#                    be the one app/android/release-cert.sha256 names
#   project-or-test  the project's key if it is given, a key made here if
#                    it is not
#
# The project's key is given as NOVRA_KEYSTORE_BASE64 (the keystore, in
# base64), NOVRA_KEYSTORE_PASSWORD and NOVRA_KEY_PASSWORD. The key is called
# "novra" in its keystore unless NOVRA_KEY_ALIAS says otherwise.
# Whichever key signs, each APK's signature is then checked and the APK is
# asked who signed it, and the answer has to be that key. NOTE, a file, is
# given a sentence that says which key it was.
set -euo pipefail

TAG=${1:?the version, as v1.2.3}
NOTE=${2:-/dev/null}
SIGNING=${NOVRA_SIGNING:-test}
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

case "$SIGNING" in
test | project) ;;
project-or-test) if [ -n "${NOVRA_KEYSTORE_BASE64:-}" ]; then SIGNING=project; else SIGNING=test; fi ;;
*) fail "NOVRA_SIGNING is test, project or project-or-test, not '$SIGNING'" ;;
esac

project=$(tr -d '[:space:]' < app/android/release-cert.sha256)
keytool=$(command -v keytool || echo "${JAVA_HOME:-}/bin/keytool")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export NOVRA_KEYSTORE="$work/key.p12"

if [ "$SIGNING" = project ]; then
	[ -n "${NOVRA_KEYSTORE_BASE64:-}" ] || fail "the project's key was asked for and is not there: the repository needs the secrets NOVRA_KEYSTORE_BASE64, NOVRA_KEYSTORE_PASSWORD and NOVRA_KEY_PASSWORD (docs/android.md)"
	export NOVRA_KEY_ALIAS="${NOVRA_KEY_ALIAS:-novra}"
	printf '%s' "$NOVRA_KEYSTORE_BASE64" | base64 -d > "$NOVRA_KEYSTORE" 2> /dev/null || fail "NOVRA_KEYSTORE_BASE64 is not base64: it has to be the keystore file, whole, as base64 writes it"
else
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
fi
# What builds the app needs the file, not the text it was made from.
unset NOVRA_KEYSTORE_BASE64

# The certificate of the key that is to sign: what an APK names its signer by.
"$keytool" -exportcert -keystore "$NOVRA_KEYSTORE" -storepass:env NOVRA_KEYSTORE_PASSWORD \
	-alias "$NOVRA_KEY_ALIAS" -file "$work/cert.der" > "$work/keytool.log" 2>&1 ||
	fail "the keystore does not open with NOVRA_KEYSTORE_PASSWORD, or holds no key called '$NOVRA_KEY_ALIAS'"
signer=$(sha256sum < "$work/cert.der" | cut -d' ' -f1)

if [ "$SIGNING" = project ]; then
	[ "$signer" = "$project" ] || fail "the key that was given is not the project's: its certificate is $signer, and app/android/release-cert.sha256 names $project"
	echo "The APKs are signed with the project's key, whose certificate has the SHA-256 \`$signer\`. They install over earlier releases signed with it." > "$NOTE"
else
	echo "The APKs are signed with a key made for this build alone: this is a trial build, not a release. It installs, but not over the released app, nor the released app over it." > "$NOTE"
fi
echo "signing with: $SIGNING ($signer)"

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
	# The signature holds, and the one signer the APK names is the key it
	# was to be signed with.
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

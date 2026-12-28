#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Builds Novra for macOS, for Intel and Apple processors in one, and puts
# it in dist/ as Novra-macos-universal.dmg: the app with the engine novrad
# inside it, which the app makes the system's service the first time
# (novrad install, with the user's password). The engine is the core's at
# the version go.mod names. Run on macOS with Flutter
# (scripts/install-flutter.sh), Go and Xcode:
#
#   scripts/macos-release.sh v1.2.3
#
# It is not signed by a developer, only for the machine itself (ad hoc):
# macOS asks the user to allow it once, in System Settings, Privacy &
# Security, "Open Anyway".
set -euo pipefail

TAG=${1:?the version, as v1.2.3}
cd "$(dirname "$0")/.."

fail() {
	echo "$*" >&2
	exit 1
}

version="${TAG#v}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.-]+)?$ ]] || fail "not a version: $TAG"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p dist

# The engine for both processors, in one file. The command line is not
# packed: novra and Novra would be one file to macOS.
core=github.com/iprodev/novracore
engine=$(go list -m -f '{{.Version}}' "$core")
for arch in amd64 arm64; do
	CGO_ENABLED=0 GOOS=darwin GOARCH=$arch go build -trimpath -ldflags '-s -w -buildid=' -o "$work/novrad-$arch" "$core/cmd/novrad"
done
lipo -create -output "$work/novrad" "$work/novrad-amd64" "$work/novrad-arm64"
lipo -info "$work/novrad"

# The app. Its version is the release's; it knows the engine's, to tell
# an older one.
(
	cd app
	flutter pub get > /dev/null
	flutter build macos --release --build-name="${version%%[-+]*}" \
		--dart-define=NOVRA_APP_VERSION="$version" --dart-define=NOVRA_ENGINE_VERSION="$engine"
)
app="app/build/macos/Build/Products/Release/Novra.app"
[ -x "$app/Contents/MacOS/Novra" ] || fail "the app was not built as Novra.app"
cp "$work/novrad" "$app/Contents/MacOS/novrad"
cp LICENSE "$app/Contents/Resources/LICENSE"
# Signed again for this machine, with the engine in it.
codesign --force --deep --sign - "$app"
codesign --verify --deep --strict "$app"
lipo -info "$app/Contents/MacOS/Novra"

dmg="$work/dmg"
mkdir -p "$dmg"
cp -R "$app" "$dmg/"
ln -s /Applications "$dmg/Applications"
rm -f dist/Novra-macos-universal.dmg
# On GitHub's machines something at times holds the volume for a moment.
for try in 1 2 3 4; do
	hdiutil create -volname Novra -srcfolder "$dmg" -ov -format UDZO dist/Novra-macos-universal.dmg && break
	[ "$try" != 4 ] || fail "the disk image could not be made"
	sleep 10
done
ls -l dist/Novra-macos-universal.dmg

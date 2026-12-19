#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Builds Novra for Linux, for the processor of this machine, and puts it
# in dist/ as a .deb and an .rpm: the app, the command line novra, and the
# engine novrad as the system's service, whose unit and group come from
# the core at the version go.mod names (packaging/linux there). With
# APPIMAGETOOL (appimagetool's path) also as an AppImage,
# Novra-linux-<x64|arm64>.AppImage: one file that runs as it is, the app
# with the engine beside it, which the app makes the system's service the
# first time (novrad install, with the computer's password). The app's
# own workflow runs it for every change, with a version of its own, so
# that a release does nothing that was not tried before.
#
#   scripts/linux-release.sh v1.2.3
#
# It needs Flutter (scripts/install-flutter.sh), Go, the GTK headers
# Flutter's Linux builds need, rsvg-convert, and nfpm (go install).
set -euo pipefail

TAG=${1:?the version, as v1.2.3}
cd "$(dirname "$0")/.."

fail() {
	echo "$*" >&2
	exit 1
}

version="${TAG#v}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.-]+)?$ ]] || fail "not a version: $TAG"
arch=$(go env GOARCH)
case "$arch" in
amd64) flutter_arch=x64 image_arch=x86_64 ;;
arm64) flutter_arch=arm64 image_arch=aarch64 ;;
*) fail "Novra for Linux is built for amd64 and arm64, not $arch" ;;
esac

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
root="$work/root"
mkdir -p "$root" dist

# The command line and the engine, from the core go.mod names: static, as
# the core's own releases are. They know their version from the module.
core=github.com/iprodev/novracore
for program in novra novrad; do
	CGO_ENABLED=0 go build -trimpath -ldflags '-s -w -buildid=' -o "$root/$program" "$core/cmd/$program"
done
"$root/novrad" version
core_dir=$(go mod download "$core" > /dev/null && go list -m -f '{{.Dir}}' "$core")
[ -f "$core_dir/packaging/linux/novrad.service" ] || fail "the core $(go list -m -f '{{.Version}}' "$core") has no packaging/linux: it is older than the system's service"
cp "$core_dir/packaging/linux/novrad.service" "$core_dir/packaging/linux/novra.sysusers" "$root/"

# The app. Its version is the release's; it knows the engine's, to tell
# an older one the AppImage installed.
engine=$(go list -m -f '{{.Version}}' "$core")
(
	cd app
	flutter pub get > /dev/null
	flutter build linux --release --build-name="${version%%[-+]*}" \
		--dart-define=NOVRA_APP_VERSION="$version" --dart-define=NOVRA_ENGINE_VERSION="$engine"
)
cp -r "app/build/linux/$flutter_arch/release/bundle" "$root/app"
[ -x "$root/app/novra-app" ] || fail "the app was not built as novra-app"

cp packaging/linux/app.iprodev.novra.desktop packaging/linux/app.iprodev.novra.svg \
	packaging/linux/postinstall.sh packaging/linux/preremove.sh packaging/linux/postremove.sh LICENSE "$root/"
rsvg-convert -w 256 -h 256 packaging/linux/app.iprodev.novra.svg -o "$root/app.iprodev.novra.png"

config=$(pwd)/packaging/linux/nfpm.yaml
for packager in deb rpm; do
	(cd "$root" && NOVRA_VERSION="$version" NOVRA_ARCH="$arch" \
		nfpm package --config "$config" --packager "$packager" --target "$work/" > /dev/null)
done
deb=$(find "$work" -maxdepth 1 -name '*.deb')
rpm=$(find "$work" -maxdepth 1 -name '*.rpm')
[ -n "$deb" ] && [ -n "$rpm" ] || fail "nfpm made no packages"

# What a package has to hold.
listing=$(dpkg-deb --contents "$deb")
for path in ./usr/bin/novra ./usr/bin/novrad ./usr/bin/novra-app ./usr/lib/novra/novra-app ./usr/lib/novra/lib/libapp.so \
	./usr/lib/systemd/system/novrad.service ./usr/lib/sysusers.d/novra.conf ./usr/share/applications/app.iprodev.novra.desktop; do
	grep -q " $path\( \|$\)" <<<"$listing" || fail "$deb does not hold $path"
done
dpkg-deb --field "$deb" Package Version Architecture Depends

cp "$deb" "dist/novra-linux-$arch.deb"
cp "$rpm" "dist/novra-linux-$arch.rpm"
ls -l dist/novra-linux-"$arch".*

# The AppImage: the app, the engine beside it, the menu entry and icon.
if [ -n "${APPIMAGETOOL:-}" ]; then
	appdir="$work/Novra.AppDir"
	mkdir -p "$appdir/usr/lib/novra"
	cp -r "$root/app/." "$appdir/usr/lib/novra/"
	cp "$root/novrad" "$appdir/usr/lib/novra/novrad"
	sed 's|^Exec=.*|Exec=novra-app %u|' packaging/linux/app.iprodev.novra.desktop > "$appdir/app.iprodev.novra.desktop"
	cp "$root/app.iprodev.novra.png" "$appdir/app.iprodev.novra.png"
	cp "$root/app.iprodev.novra.png" "$appdir/.DirIcon"
	cat > "$appdir/AppRun" << 'APPRUN'
#!/bin/sh
here=$(dirname "$(readlink -f "$0")")
exec "$here/usr/lib/novra/novra-app" "$@"
APPRUN
	chmod 0755 "$appdir/AppRun"
	image="dist/Novra-linux-$flutter_arch.AppImage"
	ARCH=$image_arch "$APPIMAGETOOL" --no-appstream "$appdir" "$image" > /dev/null
	chmod 0755 "$image"
	ls -l "$image"
fi

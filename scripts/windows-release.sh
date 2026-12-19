#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Builds Novra for Windows and puts its installer in dist/:
# Novra-windows-x64-setup.exe on an Intel/AMD machine, or
# Novra-windows-arm64-setup.exe on an Arm one (Flutter builds for the kind it
# runs on), with the app, the engine novrad as the system's service, and
# Wintun's driver for the tunnel device. The engine
# is the core's at the version go.mod names. Run on Windows, in Git Bash,
# with Flutter (scripts/install-flutter.sh), Go, Python and Inno Setup 6:
#
#   scripts/windows-release.sh v1.2.3
set -euo pipefail

TAG=${1:?the version, as v1.2.3}
cd "$(dirname "$0")/.."

# Wintun, by the people who make WireGuard: its licence lets it go with
# programs that use it, unchanged.
WINTUN_URL=https://www.wintun.net/builds/wintun-0.14.1.zip
WINTUN_SHA256=07c256185d6ee3652e09fa55c0b673e2624b565e02c4b9091c79ca7d2f24ef51

fail() {
	echo "$*" >&2
	exit 1
}

version="${TAG#v}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.-]+)?$ ]] || fail "not a version: $TAG"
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
arch=$(windows_arch)
goarch=${arch/x64/amd64}
setup="Novra-windows-$arch-setup.exe"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
root="$work/root"
mkdir -p "$root" dist

# The engine, from the core go.mod names. The command line is not packed:
# novra.exe and Novra.exe would be one file to Windows.
core=github.com/iprodev/novracore
engine=$(go list -m -f '{{.Version}}' "$core")
CGO_ENABLED=0 GOOS=windows GOARCH=$goarch go build -trimpath -ldflags '-s -w -buildid=' -o "$root/novrad.exe" "$core/cmd/novrad"

curl -sSfLo "$work/wintun.zip" "$WINTUN_URL"
got=$(sha256sum "$work/wintun.zip" | cut -d' ' -f1)
[ "$got" = "$WINTUN_SHA256" ] || fail "wintun.zip: sha256 $got, not $WINTUN_SHA256"
(cd "$work" && python -m zipfile -e wintun.zip .)
cp "$work/wintun/bin/$goarch/wintun.dll" "$root/"
cp "$work/wintun/LICENSE.txt" "$root/wintun-LICENSE.txt"

# The app. Its version is the release's; it knows the engine's, to tell
# an older one.
(
	cd app
	flutter pub get > /dev/null
	flutter build windows --release --build-name="${version%%[-+]*}" \
		--dart-define=NOVRA_APP_VERSION="$version" --dart-define=NOVRA_ENGINE_VERSION="$engine"
)
[ -d "app/build/windows/$arch/runner/Release" ] || fail "Flutter did not build for $arch: $(ls app/build/windows)"
cp -r "app/build/windows/$arch/runner/Release/." "$root/"
[ -f "$root/Novra.exe" ] || fail "the app was not built as Novra.exe"
# What programs built with Visual C++ need to start, for a Windows that has
# not got it: beside the app, as Microsoft lets them go with a program.
for dll in msvcp140.dll vcruntime140.dll vcruntime140_1.dll; do
	[ -f "/c/Windows/System32/$dll" ] || fail "this machine has no $dll to pack"
	cp "/c/Windows/System32/$dll" "$root/"
done
cp LICENSE "$root/LICENSE.txt"

iscc=$(command -v iscc || true)
[ -n "$iscc" ] || iscc="/c/Program Files (x86)/Inno Setup 6/ISCC.exe"
[ -x "$iscc" ] || fail "no Inno Setup 6 (iscc)"
"$iscc" -Q "-DVersion=${version%%[-+]*}" "-DArch=$arch" "-DSource=$(cygpath -w "$root")" "-DOutput=$(cygpath -w "$PWD/dist")" "$(cygpath -w "$PWD/packaging/windows/novra.iss")"
[ -f "dist/$setup" ] || fail "Inno Setup made no installer"
ls -l "dist/$setup"

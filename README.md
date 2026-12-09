# Novra

**English** · [فارسی](README.fa.md)

Novra gets you onto the open internet from heavily censored networks — even
during shutdowns when the only thing still leaving the country is DNS through
domestic resolvers.

It is one engine that stacks a few well-defined layers in whatever order the
network allows, finds a working path on its own, and pairs with a single
static server binary.

Novra is three repositories:

| Repository | What it is |
|------------|------------|
| **Novra** (this one) | the Android app |
| [NovraCore](https://github.com/iprodev/NovraCore) | the engine, the command line client `novra` and its service `novrad` |
| [NovraServer](https://github.com/iprodev/NovraServer) | `novra-server`, the program a server's operator runs |

```
your apps
  └─ Novra engine
       └─ exit      WARP (MASQUE / WireGuard), own relay, or direct
          └─ session   Noise + KCP, or QUIC
             └─ wire      DNS queries and answers
                └─ carrier   many resolvers at once, UDP / TCP / DoT / DoH
```

## The Android app

The app is the engine with a screen, in
Persian and English: one button to connect, the way the connection takes
drawn stage by stage, profiles from a link or made with WARP in the app,
sites inside Iran reached directly if you choose, and a tile in the quick
settings. It is a VPN app: the whole phone goes through the tunnel, with no
root and no Termux.

Take
[`Novra-arm64-v8a.apk`](https://github.com/iprodev/Novra/releases/latest/download/Novra-arm64-v8a.apk)
from the latest release and open it; Android asks once whether your browser
may install apps. In the app, paste a `novra://` link or make a WARP
profile, and connect. Old 32-bit phones take `Novra-armeabi-v7a.apk`. Every
release is signed with the project's key;
[Novra for Android](docs/android.md#signing) says how to check an APK.

<p>
  <img src="docs/img/app-home.png" width="230" alt="">
  <img src="docs/img/app-profiles.png" width="230" alt="">
  <img src="docs/img/app-settings.png" width="230" alt="">
</p>

The app: connected, with the way it takes; the profiles; the settings.

## The command line, and a server of your own

The same engine has a command line, which also runs in Termux and on
routers: [NovraCore](https://github.com/iprodev/NovraCore) has the programs and says what they can do —
the DNS tunnel, exiting through Cloudflare WARP, scanning for resolvers and
endpoints that work, routing rules, a tunnel device for the whole system.

A DNS tunnel needs a server outside the censored network:
[NovraServer](https://github.com/iprodev/NovraServer) says how to run one and how to make the `novra://`
links its users paste into the app. A WARP profile needs no server; the app
makes one itself.

## Documentation

- [Novra for Android](docs/android.md) — how the app is put together, built, tested and signed.
- [Architecture](https://github.com/iprodev/NovraCore/blob/main/docs/ARCHITECTURE.md) — how Novra is built and why, and the [roadmap](https://github.com/iprodev/NovraCore/blob/main/docs/ARCHITECTURE.md#19-roadmap).
- [What is known about WARP](https://github.com/iprodev/NovraCore/blob/main/docs/protocols/warp.md).

## Building

The app needs Go, Flutter and the Android SDK and NDK. Its engine is the
core, taken as a Go module at the version [`go.mod`](go.mod) names and bound
for Android when the app is built:

```sh
scripts/install-flutter.sh          # the Flutter SDK the app is built with; prints its bin directory
make android-check                  # flutter analyze and the app's tests
make android-apk                    # the engine (gomobile) and the APKs
```

[Novra for Android](docs/android.md) says more.

## Platforms

Android, Windows, macOS, Linux and OpenWrt (including MIPS routers). The
engine and server are Go; the app UI is Flutter; Android adds a thin Kotlin
`VpnService` shell. The app is for Android so far; the other platforms have
the command line.

## Licence

Copyright © 2026 The Novra Authors.

Novra is free software under the [GNU Affero General Public License v3.0 or
later](LICENSE). You may use, study, change and share it. If you distribute it,
or run a modified version that others use over a network (for example a
modified `novra-server`), you must offer them the source code of your version
under the same licence.

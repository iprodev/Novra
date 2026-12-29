# Novra

**English** · [فارسی](README.fa.md)

Novra gets you onto the open internet from heavily censored networks — in
China, Russia, Iran, Turkmenistan or wherever the internet is filtered — even
during shutdowns when the only thing still leaving the country is DNS through
domestic resolvers.

It is one engine that stacks a few well-defined layers in whatever order the
network allows, finds a working path on its own, and pairs with a single
static server binary.

Novra is three repositories:

| Repository | What it is |
|------------|------------|
| **Novra** (this one) | the app, for Android and Linux |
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
English, Persian, Chinese, Russian, Turkish, Arabic and Kurdish (Sorani): one ring that says
whether it is connected and is the button that changes it, with the server
under it and what the server says is left of the account (the way it is
connected over, where the tunnel comes out, with its address, network and
place, and what it carried, are in its details),
servers
from a link, a subscription address (a panel's page for a customer, fetched
again on its own, through the tunnel, as often as you or the panel say; each
subscription a group of its own with its name and icon, what is left of the account
and until when, and its settings) or a QR code (with the camera, from a picture, or a picture
shared from another app) or made with WARP in the app, the fastest of a
server's ways found and kept while connected (and tried first the next
time), DNS taken only while no other way works, a way through a CDN begun
behind a known site's name where the network stops it by its own, ways put in the
order you choose, resolvers found from your own network for a DNS tunnel,
your own resolvers for every DNS tunnel, each resolver asked in TXT, AAAA
or A records, whichever it lets through, and how each one fares,
one routing, as a list of rules made with a few taps (a site, a
country, a ready list such as ads or Telegram, addresses, torrents; through
the tunnel, directly, blocked or through another server) or written as
JSON, with a check of where any site goes and the routing of a v2rayNG or
Xray configuration brought over, a light and a dark look, a speed test through the
tunnel and, for WARP, a look for a faster way while connected, a
connection that goes on when the way under it is cut or the phone changes
network (with a Novra server, which can also carry it over a second way kept
ready, or over several at once), each server pinged, sorted by it and those that time out deleted,
the tunnel kept up while you switch servers, the tunnel shared with the
devices on your Wi-Fi or hotspot (SOCKS5 and HTTP, with a password), a
backup of the servers and settings in a file, the DNS through the tunnel
and IPv4 alone if you wish, a check for a newer version, and a tile in the
quick settings. News and help are on Telegram:
[t.me/NovraApp](https://t.me/NovraApp) and
[t.me/NovraSupport](https://t.me/NovraSupport). It is a VPN app: the whole phone goes through the tunnel, or only
the apps you choose, or all but them, with no root and no Termux.

Take
[`Novra-arm64-v8a.apk`](https://github.com/iprodev/Novra/releases/latest/download/Novra-arm64-v8a.apk)
from the latest release and open it; Android asks once whether your browser
may install apps. In the app, paste a `novra://` link, scan its QR code, or
paste the subscription address you were given, or make a free WARP, and connect. Old 32-bit phones take `Novra-armeabi-v7a.apk`. Every
release is signed with the project's key;
[Novra for Android](docs/android.md#signing) says how to check an APK.

<p>
  <img src="docs/img/app-home.png" width="200" alt="">
  <img src="docs/img/app-servers.png" width="200" alt="">
  <img src="docs/img/app-routing.png" width="200" alt="">
  <img src="docs/img/app-settings.png" width="200" alt="">
</p>

The app: connected; the servers; the routing; the settings.

## Novra for Linux

The same app on a Linux computer, with the engine as the system's service:
the whole computer goes through the tunnel. Take
[`novra-linux-amd64.deb`](https://github.com/iprodev/Novra/releases/download/v0.21.0/novra-linux-amd64.deb)
or [`.rpm`](https://github.com/iprodev/Novra/releases/download/v0.21.0/novra-linux-amd64.rpm)
(`arm64` for 64-bit ARM computers) from v0.21.0, for Ubuntu 22.04, Debian
12, Fedora 36 or later. (For now only the Android app is released; the
Linux packages will come back with later releases.)

```sh
sudo apt install ./novra-linux-amd64.deb       # or: sudo dnf install ./novra-linux-amd64.rpm
```

and open Novra from the applications menu. Whoever installs it may use it;
[Novra for Linux](docs/linux.md) says how to let others in, and how it is
put together.

## The command line, and a server of your own

The same engine has a command line, which also runs in Termux and on
routers: [NovraCore](https://github.com/iprodev/NovraCore) has the programs and says what they can do —
the DNS tunnel, exiting through Cloudflare WARP, scanning for resolvers and
endpoints that work, routing rules, a tunnel device for the whole system.

A DNS tunnel needs a server outside the censored network:
[NovraServer](https://github.com/iprodev/NovraServer) says how to run one and how to make the `novra://`
links its users paste into the app;
[NovraPanel](https://github.com/iprodev/NovraPanel) manages the users of
several such servers from one web page. A WARP profile needs no server; the
app makes one itself.

## Documentation

- [Novra for Android](docs/android.md) — how the app is put together, built, tested and signed.
- [Novra for Linux](docs/linux.md) — the app on a computer, with the engine as the system's service.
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

[Novra for Android](docs/android.md) says more. For Linux, `make linux-packages`
makes the `.deb` and `.rpm` ([Novra for Linux](docs/linux.md#building)).

## Platforms

Android, Windows, macOS, Linux and OpenWrt (including MIPS routers). The
engine and server are Go; the app UI is Flutter; Android adds a thin Kotlin
`VpnService` shell. The app is for Android and Linux so far; the other
platforms have the command line.

## Licence

Copyright © 2026 The Novra Authors.

Novra is free software under the [GNU Affero General Public License v3.0 or
later](LICENSE). You may use, study, change and share it. If you distribute it,
or run a modified version that others use over a network (for example a
modified `novra-server`), you must offer them the source code of your version
under the same licence.

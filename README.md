# Novra

**English** · [فارسی](README.fa.md)

Novra gets you onto the open internet from heavily censored networks — even
during shutdowns when the only thing still leaving the country is DNS through
domestic resolvers.

It is one engine that stacks a few well-defined layers in whatever order the
network allows, finds a working path on its own, and pairs with a single
static server binary.

```
your apps
  └─ Novra engine
       └─ exit      WARP (MASQUE / WireGuard), own relay, or direct
          └─ session   Noise + KCP, or QUIC
             └─ wire      DNS queries and answers
                └─ carrier   many resolvers at once, UDP / TCP / DoT / DoH
```

## Status

**Milestones M1 and M2 — DNS tunnel, resolver pool, scanner, encrypted
resolvers, harder-to-spot traffic, UDP.** A client and server tunnel TCP through DNS queries sent
via ordinary recursive resolvers, encrypted with Noise and made reliable with
KCP. Resolvers are reached over UDP, TCP, DNS over TLS or DNS over HTTPS, the
last two with the TLS handshake of a browser.
Queries are spread over a pool of resolvers that are scored by speed and loss,
and dead ones are set aside on their own; `novra scan` finds resolvers that
work. The client offers a SOCKS5 proxy for TCP and UDP, which can be shared
with other devices behind a password. Novra also speaks dnstt's wire format
and works with stock dnstt clients and servers in both directions.

**Milestone M3 — exiting through Cloudflare WARP.** `novra warp register`
creates a Cloudflare WARP device and gives a link that exits through WARP,
directly or on top of a DNS tunnel, so the address the world sees is
Cloudflare's and the tunnel server sees only an encrypted tunnel. One link
and one device reach WARP three ways, tried in turn: over WireGuard, over
MASQUE (HTTP/3 on UDP 443), the protocol of WARP's newer clients, and over
MASQUE on HTTP/2 (TCP 443), which is slow and gets through where UDP does
not. All are tested against stand-ins built from what is known of WARP;
WireGuard and MASQUE over HTTP/3 have connected to Cloudflare itself, the
rest has not been run there yet. See
[what is known about WARP](docs/protocols/warp.md) for what has been run
where.

**Milestone M4 — the engine as a service.** `novrad` keeps
profiles, connects one and keeps it connected: it checks that the tunnel
carries traffic, notices when it stops, and connects again. It remembers
which way of a profile connected on which network and tries that first.
`novra` tells it what to do. Routing rules say what goes through the tunnel:
destinations inside Iran can be reached directly, so that banks and public
services there keep working, and others refused. On Linux, as root, a tunnel
device takes the whole system's traffic, DNS included.

**Milestone M5 — the Android app.** The same engine with a screen, in
Persian and English: one button to connect, the way the connection takes
drawn stage by stage, profiles from a link or made with WARP in the app,
sites inside Iran reached directly if you choose, and a tile in the quick
settings. It is a VPN app: the whole phone goes through the tunnel, with no
root and no Termux. See [Novra for Android](docs/android.md) and the
[roadmap](docs/ARCHITECTURE.md#19-roadmap).

## Download

**The Android app.** Take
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

**The command line programs.** Every release on the
[Releases page](https://github.com/iprodev/Novra/releases)
has static binaries for Linux (including MIPS routers), Windows, macOS and
Android, with SHA-256 checksums in `sha256sums.txt`. On a phone, the Android
binary runs in [Termux](https://termux.dev):

```sh
curl -LO https://github.com/iprodev/Novra/releases/latest/download/novra-android-arm64
chmod +x novra-android-arm64
./novra-android-arm64 connect 'novra://…'
```

On a 64-bit Linux server, take `novra-server-linux-amd64` (or `-arm64`).

## Quick start

**Server** (a VPS outside the censored network). Point an `NS` record for the
tunnel zone, for example `t.example.com`, at a name that resolves to the
server, open port 53 for UDP and TCP, then:

```sh
novra-server keygen -key server.key
novra-server run -zone t.example.com -key server.key
```

Make a link for clients, listing the resolvers they should use:

```sh
novra-server link -zone t.example.com -key server.key -resolver 8.8.8.8 -resolver 1.1.1.1
```

A resolver can be reached in four ways. Mix them freely; the client uses
whichever answer best:

| Resolver                                  | Reached over                  |
|-------------------------------------------|-------------------------------|
| `192.0.2.1`                               | UDP                           |
| `tcp://192.0.2.1`                         | TCP                           |
| `tls://192.0.2.1`                         | DNS over TLS                  |
| `tls://dns.example#192.0.2.1`             | DNS over TLS, by name         |
| `https://192.0.2.1/dns-query`             | DNS over HTTPS                |
| `https://dns.example/dns-query#192.0.2.1` | DNS over HTTPS, by name       |

A resolver given by name needs its IP address after `#`: Novra never looks
names up through the system, where the answer may be forged.

**Looking less like a tunnel.** Add `-stealth` when making the link, and the
client's queries get names about half as long, in labels of no fixed length.
Downloads are hardly affected; uploads are several times slower. With
`-record aaaa`, answers come as IPv6 addresses instead of text records, which
gets through resolvers that block or throttle TXT, at about half the download
speed. The server needs no setting for either. More can be set in the profile
itself
(`novra link decode`, edit, `novra link encode`): which browser's TLS
handshake TLS and HTTPS resolvers see (`fingerprint`, Chrome by default), a
limit on queries per second to each resolver (`rate_limit`), and ordinary
lookups mixed in at random intervals (`cover`). See
[the architecture](docs/ARCHITECTURE.md#62-dns).

**Client.** Connect with the link and point applications at the SOCKS5 proxy
on `127.0.0.1:1080`:

```sh
novra connect 'novra://…'
```

To share the tunnel with other devices on your network, for example a laptop
on a phone's hotspot, listen on a network address and set a password:

```sh
novra connect -listen 0.0.0.0:1080 -auth USER:PASSWORD 'novra://…'
```

To use an existing dnstt server that forwards to a SOCKS5 proxy, make the link
with `-protocol dnstt -exit socks5 -pubkey <its public key>`.

**Exiting through Cloudflare WARP.** Register a device once and keep the link
it prints; it holds the device's keys, so it is yours alone:

```sh
novra warp register                      # WARP straight from this network
novra warp register -masque              # the same, trying MASQUE before WireGuard
novra warp register -over 'novra://…'    # WARP on top of a DNS tunnel
novra connect 'novra://…the new link…'
```

The link reaches WARP with one device over WireGuard, over MASQUE, and over
MASQUE on HTTP/2, and `novra connect` tries them in that order until one
connects. They look different on the wire — WireGuard on its own UDP ports,
MASQUE as QUIC on UDP 443, MASQUE on HTTP/2 as TLS on TCP 443 — so where one
is blocked another may pass. Cloudflare knows a device by one key at a time,
its WireGuard key or its MASQUE key; going from one to the other is a
request to WARP's API, which Novra makes when it is needed. If a link does
not connect, `novra connect -v` says what the endpoint did.

On a network where the tunnel a link tries first never connects, every start
waits for it to fail. Put the one that works in front:

```sh
novra warp prefer masque 'novra://…your WARP link…'      # or wireguard, or masque-h2
```

Where the endpoint in a link is blocked, `novra warp scan` finds ones that
answer, and with `-set` prints the link again with the fastest. It looks for
the tunnel the link tries first; `-wireguard` or `-masque` names the other:

```sh
novra warp scan -set 'novra://…your WARP link…'
```

**Finding resolvers that work.** Put candidate resolvers in a file, one or
more per line (any of the forms above, or CIDR ranges such as `192.0.2.0/24`
and `tcp://192.0.2.0/24`), and let `novra scan` test them against your server. With `-top`, it prints your link again with the fastest
ones:

```sh
novra scan -link 'novra://…' -top 10 resolvers.txt
```

**Keeping profiles, and running as a service.** A link can be kept under a
name and connected by it:

```sh
novra profile add 'novra://…'       # prints the name it got, e.g. warp
novra connect warp                  # in this terminal, until stopped
```

Or let `novrad` hold the connection, and tell it what to do from anywhere:

```sh
novrad &                            # the engine; it stays when the terminal goes
novra up warp                       # connect, and wait until it is connected
novra status
novra log                           # follow what it does
novra down
novra settings set connect_on_start warp   # connect when novrad starts
```

Either way the connection is watched: when the tunnel stops carrying
traffic it is made again, and the way that connected is tried first next
time on that network. `novra settings` shows what can be set.

**What goes through the tunnel.** Everything, unless the routing rules say
otherwise. To reach destinations inside Iran directly (banks and public
services there refuse visitors from abroad) and the local network too:

```sh
novra settings set routing.direct iran,private
novra route example.ir example.com 192.168.1.1   # what the rules make of them
```

`iran` holds the names under `.ir` and the addresses registered in Iran;
`private` holds this device and the local network. Both are part of the
program and nothing is fetched. A list of your own is a file with a name, an
address or a prefix on each line, and rules can also refuse destinations or
choose by port; see
[the router](docs/ARCHITECTURE.md#53-router). The rules take effect with the
next connection. An application that hands the proxy names (`socks5h://`, or
"proxy DNS" in a browser) is routed by name, one that hands it addresses by
address: Novra looks nothing up to decide.

**The whole system, not one application** (Linux, as root). With a tunnel
device every application's traffic goes through the tunnel without being
told about a proxy, and so does every DNS query:

```sh
novra settings set tun.enabled true
sudo novra connect warp             # or: sudo novrad
```

The local network stays reachable, the routing rules apply as with the
proxy, and stopping puts the system's routing back. Names are looked up
through the tunnel (`tun.dns`), except those the rules send directly. On
Android this needs the app, which is the next milestone: a program started
from Termux may not open a device.

## Documentation

- [Architecture](docs/ARCHITECTURE.md) — how Novra is built and why.
- [The control API](docs/control-api.md) — how a program drives `novrad`.
- [Novra for Android](docs/android.md) — how the app is put together, built and signed.
- [What is known about WARP](docs/protocols/warp.md).

## Building

Requires Go (version in [`go.mod`](go.mod)). No C toolchain is needed.

```sh
make            # checks, tests, and a build into ./bin
make race       # tests with the race detector
make fuzz       # fuzz the link, DNS and resolver-address parsers
make cross      # static binaries for every release target into ./dist
```

The Android app also needs Flutter and the Android SDK and NDK; see
[Novra for Android](docs/android.md).

## Platforms

Android, Windows, macOS, Linux and OpenWrt (including MIPS routers). The
engine and server are Go; the app UI is Flutter; Android adds a thin Kotlin
`VpnService` shell.

## Licence

Copyright © 2026 The Novra Authors.

Novra is free software under the [GNU Affero General Public License v3.0 or
later](LICENSE). You may use, study, change and share it. If you distribute it,
or run a modified version that others use over a network (for example a
modified `novra-server`), you must offer them the source code of your version
under the same licence.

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

**Milestones M1 and M2a — DNS tunnel, resolver pool and scanner.** A client and server tunnel TCP through DNS
queries sent via ordinary recursive resolvers, encrypted with Noise and made
reliable with KCP. Queries are spread over a pool of resolvers that are
scored by speed and loss, and dead ones are set aside on their own;
`novra scan` finds resolvers that work. The client offers a SOCKS5 proxy. Novra also speaks dnstt's
wire format and works with stock dnstt clients and servers in both
directions. Next up: TCP, DoT and DoH to resolvers (M2b), then WARP (M3). See the [roadmap](docs/ARCHITECTURE.md#19-roadmap).

## Download

Every release on the [Releases page](https://github.com/iprodev/Novra/releases)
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
server, open UDP port 53, then:

```sh
novra-server keygen -key server.key
novra-server run -zone t.example.com -key server.key
```

Make a link for clients, listing the resolvers they should use:

```sh
novra-server link -zone t.example.com -key server.key -resolver 8.8.8.8 -resolver 1.1.1.1
```

**Client.** Connect with the link and point applications at the SOCKS5 proxy
on `127.0.0.1:1080`:

```sh
novra connect 'novra://…'
```

To use an existing dnstt server that forwards to a SOCKS5 proxy, make the link
with `-protocol dnstt -exit socks5 -pubkey <its public key>`.

**Finding resolvers that work.** Put candidate resolvers in a file, one or
more per line (IPs, `IP:port` or CIDR ranges), and let `novra scan` test them
against your server. With `-top`, it prints your link again with the fastest
ones:

```sh
novra scan -link 'novra://…' -top 10 resolvers.txt
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md) — how Novra is built and why.

## Building

Requires Go (version in [`go.mod`](go.mod)). No C toolchain is needed.

```sh
make            # checks, tests, and a build into ./bin
make race       # tests with the race detector
make fuzz       # fuzz the link and DNS decoders
make cross      # static binaries for every release target into ./dist
```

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

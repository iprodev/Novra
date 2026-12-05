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

**Milestone M0 — foundations.** The architecture, core interfaces, connection
state machine, profile schema and `novra://` share links are in place, with
tests and CI. Nothing connects yet; see the [roadmap](docs/ARCHITECTURE.md#19-roadmap).

## Documentation

- [Architecture](docs/ARCHITECTURE.md) — how Novra is built and why.

## Building

Requires Go (version in [`go.mod`](go.mod)). No C toolchain is needed.

```sh
make            # gofmt check, vet, tests, build into ./bin
make race       # tests with the race detector
make cross      # static binaries for every release target into ./dist
```

Try the CLI:

```sh
./bin/novra version
./bin/novra link encode profile.json
./bin/novra link decode 'novra://...'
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

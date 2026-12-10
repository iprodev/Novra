# Novra for Linux

The app on a Linux computer, with the engine as the system's service. It
does what the Android app does — one button to connect, the way drawn stage
by stage, profiles from a link or made with WARP, sites inside your country
reached directly if you choose — for the whole computer's traffic.

## Installing

Up to v0.21.0, each release has a package for x86-64 computers (`amd64`)
and one for 64-bit ARM computers (`arm64`), as a `.deb` and an `.rpm`;
since then only the Android app is released, for now, and the packages are
built and tested by hand (workflow `linux`). They run on
Ubuntu 22.04, Debian 12, Fedora 36 and later, and on what is built on them,
with systemd.

```sh
sudo apt install ./novra-linux-amd64.deb       # Ubuntu, Debian, Mint, …
sudo dnf install ./novra-linux-amd64.rpm       # Fedora, …
```

Then open Novra from the applications menu, paste a `novra://` link or make
a WARP profile, and connect. A `novra://` link opened in a browser opens in
the app too.

What the package puts on the computer:

| | |
|---|---|
| `/usr/lib/novra/novra-app` (`/usr/bin/novra-app`) | the app |
| `/usr/bin/novrad` | the engine, run by systemd as `novrad.service`, as root with only the rights it needs (`CAP_NET_ADMIN`, `CAP_NET_BIND_SERVICE`) |
| `/usr/bin/novra` | the command line, the same as [NovraCore](https://github.com/iprodev/NovraCore)'s |
| `/var/lib/novra` | the profiles and settings, root's alone |
| the group `novra` | the users who may drive the engine |

The engine starts with the computer, and connects the chosen profile at
the start if there is one, before anyone logs in. Closing the app leaves the
connection as it is: the engine is not the app.

## Who may use it

The engine is the system's, and the app is its user's. The app reaches the
engine over its socket, `/run/novra/novrad.sock`; the engine asks the system
who is at the other end and answers root and the members of the group
`novra`. Whoever installed the package (through `sudo` or the software
centre) is put into the group; anyone else is let in with

```sh
sudo usermod -aG novra NAME
```

at once, without logging in again: the engine looks the user up when they
connect. Until then the app says so, with that command. Members may do
everything but name the files of routing lists, which the engine reads as
root; root may.

The command line turns to the same engine by itself: as a member,
`novra status`, `novra profile add 'novra://…'`, `novra up`, `novra down`
work as they are.

## The whole computer through the tunnel

On a new installation the engine is set to take the whole computer's
traffic, DNS included, through the tunnel when it connects, with no proxy
beside it — as the Android app does. `novra settings` shows it, and
`novra settings set tun.enabled false` turns the tunnel device off, after
which the engine offers only its SOCKS5 proxy (`novra settings set
socks5.listen 127.0.0.1:1080`). The local network stays reachable, and the
rules for what goes directly are the app's settings.

## Removing it

```sh
sudo apt remove novra     # or: sudo dnf remove novra
```

stops the engine, which takes the tunnel and its routing down, and removes
the programs. The profiles in `/var/lib/novra` stay; `sudo apt purge novra`
removes them too (with `dnf`, remove the directory by hand). The group
stays.

## How it is put together

- The app is the Android app's Flutter code. On a computer it talks to the
  engine over the control socket (`app/lib/socket_control.dart`; the API is
  [NovraCore's](https://github.com/iprodev/NovraCore/blob/main/docs/control-api.md)) instead of through the
  phone, connects with `engine.connect` (no VPN question: the engine has the
  rights), keeps its own settings, such as its language, in
  `~/.config/novra-app/prefs.json`, and looks for the engine again when it
  goes away. While the engine does not answer, it says why and what puts it
  right. Its window is GTK's (`app/linux`); the app runs once, and a second
  start, as from a link, is handed to the one that runs.
- `novra` and `novrad` are built from the core at the version
  [`go.mod`](../go.mod) names, static, as the core's own releases are; the
  service's unit and the group come from the same version of the core
  (`packaging/linux` there). The packages are made with
  [nfpm](https://github.com/goreleaser/nfpm) (`packaging/linux/nfpm.yaml`,
  `scripts/linux-release.sh`).
- The packages are built on Ubuntu 22.04, whose C library the app needs at
  the least.

## Building

```sh
scripts/install-flutter.sh                     # prints the directory to add to PATH
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev librsvg2-bin
go install github.com/goreleaser/nfpm/v2/cmd/nfpm@v2.46.0
make linux-packages APP_VERSION=1.2.3          # dist/novra-linux-<arch>.deb and .rpm
```

## Tests

The workflow `linux` builds the packages for amd64 and arm64 and, on each,
runs `scripts/linux-e2e.sh`: it installs the `.deb` as a user would, moves
the service into a network of its own whose way out has a real
`novra-server` and a destination that refuses what does not come through
the server, adds the profile with the command line as that user, and runs
the app from source (`app/integration_test/linux_test.dart`) under a virtual
display: it connects, the destination is reached through the tunnel, what
was carried shows on the screen, it disconnects, and the destination is out
of reach again. Then the packaged app has to start and find the engine,
and removing the package has to take the service and its routing away and
keep the profiles until they are purged. The same package is installed on
the newest Ubuntu, and the `.rpm` on Fedora.

Not tested yet: desktops other than a virtual display (GNOME, KDE and the
rest, with their tray and their software centres), distributions without
systemd, and a computer with a real network behind a censor.

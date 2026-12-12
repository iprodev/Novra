# Novra for Android

The app is the engine with a screen. The engine is the same Go code the
command line programs are built from, [Novra's core](https://github.com/iprodev/NovraCore), taken as a Go
module at the version `go.mod` names; the screen is Flutter; and between
them, and between the engine and Android, is a little Kotlin that does what
only an Android app can.

## How it fits together

```
 Flutter (app/lib)                      the screens, in six languages
     │  MethodChannel "novra/control"   call(method, params) → the control API
     │  EventChannel  "novra/events"    the engine's events
 Kotlin (app/android)
     │  MainActivity      the channels; the question Android asks before an
     │                    app may be a VPN; the app's own small preferences;
     │                    QR codes, with the camera or in a picture
     │  NovraVpnService   asks the engine to connect and disconnect; gets the
     │                    tunnel device from the system when the engine asks
     │  Apps              the phone's apps, to choose which use the tunnel
     │  Qr                reads the QR code in a picture (ZXing)
     │  NovraTileService  the quick-settings tile
     │  Engine            the one engine of the process
     │  gomobile          (package app.iprodev.novra.engine.mobile)
 Go (the core's mobile)   Start, Call, NetworkChanged; a Host to call back
     └─ the core          engine, router, ingress, exits: all of Novra
```

There is one API: the
[control API](https://github.com/iprodev/NovraCore/blob/main/docs/control-api.md).
The screens call the same methods `novra` calls on `novrad`, in the same
process instead of over a socket. Connecting is the one thing that does not
go straight to the engine: Android has to ask the phone's owner first, so
the screen asks Kotlin, Kotlin asks Android, and the VPN service then calls
`engine.connect`.

The engine tells the screens of its state whenever the state changes. What
it has carried changes without that, so while a connection is on the screen
the app asks for the status again every two seconds, and not at all while
nobody is looking.

The engine opens its tunnel device by asking its host, and the host is the
VPN service: it builds the device with `VpnService.Builder`, with this app
left out of it (`addDisallowedApplication`), so that what the engine sends
to carry the tunnel does not go into the tunnel. The apps that use the
tunnel are all of them by default; in the settings they can be only those
chosen (`addAllowedApplication`, which leaves this app out by not letting
it in) or all but those chosen. The choice is kept in the app's
preferences (`apps.mode`, `apps.list`), where the service reads it each
time it builds the device: it counts from the next connection. An app
chosen that is gone is passed over; with only some apps let in and none of
them there, all apps go through. Besides the phone's apps, the list has
the system's that carry other apps' traffic where they are on the phone:
Google Play services (the notifications of many apps), the Play Store and
the download manager; with only some apps let in, an app's notifications
come through Google Play services, around the tunnel unless it is chosen
too. The descriptor is handed
to Go, which owns it from then on. Every DNS query the phone makes arrives
in the device and is answered by the engine
([architecture, §5.2](https://github.com/iprodev/NovraCore/blob/main/docs/ARCHITECTURE.md#52-dns-inside-the-tunnel)).

The profile that is connected when nobody says which — by the tile, or by
Android itself for an always-on VPN — is the one chosen in the app, kept in
the settings as `connect_on_start`.

## QR codes, and resolvers

A profile can be shown as a QR code, made in the app from its link
(package `qr`), for another phone to read. The code holds the link, keys
and all, so the app says so under it. A code is read with the camera, in
ZXing's own screen (`zxing-android-embedded`, Apache-2.0), or in a picture
the user picks, a screenshot sent in a messenger for instance, with ZXing's
reader on the phone; either way the link is then offered to be added, as
one pasted. A picture can also be shared with Novra from another app (and
so can a text with a `novra://` link in it): it is read the same way. For
a WARP profile the code says that it is one device, which two phones
cannot use at once: another phone is to have a WARP profile of its own. The camera is asked for the first time a code is scanned, and
only for that; the picture is read where it is and goes nowhere.

For a profile with a DNS tunnel, "Find resolvers" asks the engine for a
search (`scan.start` with `keep`, in the
[control API](https://github.com/iprodev/NovraCore/blob/main/docs/control-api.md)):
from the network the phone is on, the profile's own resolvers and those of
public lists are tried, and those that carry the tunnel are put first in
the profile and remembered for that network. The dialog shows how far it
got and what it found, and can stop it (going back stops it too). Each
resolver tried sees the tunnel's domain, which the dialog says.

Settings, "Resolvers and record types" (ریزالورها و نوع رکورد), shapes
every profile over DNS (`dns_tunnel` in the settings, core v0.35.0): the
user's own resolvers, asked beside each profile's own or instead of them;
the type of record the tunnel's answers come in — automatic (each resolver
in the roomiest of TXT, AAAA and A that it lets through, learned and
remembered for each network), or TXT, AAAA or A for all; and the resolvers
left out. While connected over DNS it lists the resolvers in use
(`engine.resolvers`, asked every 3 s while the screen shows): the record
type each is asked in, its round trip, its share of unanswered queries and
of all queries, and whether it is set aside for not answering. A switch
leaves one out, or lets it back in; the last one in use of a chain stays.
Resolvers added or left out are taken at once by the connection; the rest
from the next. A answers need a server of core v0.35.0 or later
(NovraServer v0.24.0); with an older one, automatic stays with TXT and AAAA
where it can.

A profile with more than one way has "Ways" (راه‌ها): the ways are put in
another order, and each can be turned off, and the profile is written back
whole (`profiles.get`, then `profiles.put` with `replace`), so that an older
WARP profile can try MASQUE first without being made again. The engine then
forgets which way connected on each network (since core v0.28.0), so the
new order is what is tried; until then the way that had connected on a
network went first there whatever the order. A way turned off (`"off":
true` on its chain, core v0.29.0) is kept and not tried, and is left out of
what the profile's tile lists; the dialog keeps at least one on. A way is
named by what it is: the WARP exit, or how a Novra server is reached ("TLS,
as a web site", "DNS tunnel"), not by the relay above it.

## Languages, countries and Xray's routing

The screens speak English, Persian, Chinese (simplified), Russian, Turkish,
Arabic and Central Kurdish, Sorani (`strings.dart`, `strings_zh.dart`,
`strings_ru.dart`, `strings_tr.dart`, `strings_ar.dart`, `strings_ckb.dart`;
Persian, Arabic and Sorani right to left). The phone's language is taken if
it is one of these, English otherwise; any other can be chosen in the
settings. Flutter has no words of its own for Sorani (copy, paste, a back
button's name), so a Sorani screen has its Persian ones. Vazirmatn draws
Persian, Arabic, Sorani, Turkish and English; Chinese and Russian are drawn whole in the phone's own
typeface, since Vazirmatn has no letters for them. Dates are in the Solar
Hijri calendar in Persian, and the Gregorian in the others, with the
Arabic-Indic digits in Sorani. The notification says its few words in all
seven.

Novra is not for one country. The settings choose a country whose sites are
reached directly — thirty where the internet is censored by name (Iran,
China, Russia, Turkmenistan, Türkiye, Belarus, Myanmar, …), any other by its
two-letter code, which the engine checks it has a list for (`geo.info`);
the routing's `direct` gets the code (`ir`, `cn`), in place of the country
before, and `iran` from before is read as `ir`. "Import an Xray routing"
takes an Xray configuration, whole or its routing section, pasted in; each
of its outbounds that goes through a tunnel (not `freedom` or `blackhole`)
can be sent through one of the user's profiles, or the one connected; the
engine reads it (`routing.import` with `apply`) and the app says how many
rules came of it and what Novra does differently from Xray. The rules in use
are counted in the settings, and can be removed.

## A Novra server's users

A link from a Novra server (core v0.29.0 and later) is a user's: it holds the
user's key, and a way for each way the server is reached (TLS on port 443,
DNS). Once connected, the engine asks the server what the user has used and
until when (`account` in the status), and the home screen shows it: what is
left of the quota and of how much, with a bar that turns red under a tenth,
or what was used where there is no quota; and the last day the access
covers, in the Solar Hijri calendar in Persian (`jalali.dart`), with the
days left. When the server turns the user away on every way, the engine
stops trying (`refusal` in the status) and the home screen says why in
words: the time has run out, the traffic is used up, the subscription is
turned off, or as many of the user's devices are connected as the server
lets be (core v0.37.0 and later: the engine names the device by a random
name kept in its store), and to ask whoever gave the link.

Beside whether it is connected and the account, the home screen shows
nothing of the connection: the way it takes, stage by stage, what it
carried (in powers of 1000, as servers count quotas), and the ways kept
ready beside it are in "Details".

## Subscriptions

A panel gives each customer a page of their own; its address, pasted where
a link is pasted, is a subscription (`profiles.import` with `url`, core
v0.38.0 and later): the engine fetches the link from it, through the
tunnel while connected, and again when the page says it is due (every six
hours from a panel), so that a server added or a way changed reaches the
app with nothing to send. A panel with a certificate of its own puts the
certificate's SHA-256 in the address (`#pin=`), which the engine trusts and
browsers leave alone. A profile that came from a page has "Update from its
subscription" in its menu (`profiles.refresh`); the ways turned off stay
off, and a new link is taken the next time the profile connects.

## The fastest way

While connected, the engine measures how long each of the profile's ways to
a Novra server takes to be built, twenty seconds after connecting and every
thirty minutes, and keeps the fastest: one to the same server takes the
session over at once, with nothing open lost, and the fastest is tried
first on that network the next time.

## A newer version

Settings, under About, has "Check for update": the engine asks GitHub for
the app's newest release (`releases.latest`), through the tunnel while
connected, where GitHub may be out of reach otherwise; when it is newer,
"Get it" opens the APK for the phone's processor in the browser.

## How fast it is, and a faster way

Connected, the home screen offers "Speed test": it says first that it
takes about twenty seconds and up to 90 MB, then asks the engine to
measure (`engine.speed`): the latency of small requests and a download and
an upload, through the tunnel to Cloudflare's speed test, with the data
centre that answered. For WARP over MASQUE straight over the network it
also offers "Faster way" (`engine.faster`): the engine measures how quickly
WARP's endpoint answers the way it is reached now and the ways a search
tries, moves the connection to one that answers clearly sooner, and
remembers it for the network. What is open through the tunnel starts again
then, so the sheet says so before it starts, and afterwards suggests the
speed test again to compare.

Settings has one experiment: "Several connections for WARP over HTTP/2"
(`experimental.masque_connections`, 1 to 4 here), which spreads that
tunnel over several TCP connections from the next connection. Whether
Cloudflare keeps more than one for a device is not known; if it does not,
the tunnel stays on one and the log says so.

## The network the phone is on

The engine remembers what worked on each network (the way that connected,
the resolvers and WARP's endpoints a search found). A network is named by
the phone's address on it, except a mobile network, which the app names by
the operator the phone is registered with (`mobile 432-11`: country and
network codes, read with no permission), since a mobile network gives
another address at each connection.

With a Novra server of core v0.32.0 or later (NovraServer v0.21.0), a
change of network, or a way cut by a censor, does not end what is open: the
session goes on over the same way once the phone is back, or over the next
way the engine finds, and a download, a call or an SSH login carries on
after a pause. The server keeps a session for 3 minutes without a way, the
phone 2. WARP profiles and older servers start again as before.

## What the app keeps, and where

Profiles, settings and the memory of which way connected are files in the
app's own directory (`files/novra`), the same store `novra` and `novrad`
use. Profiles hold keys: the app's data is left out of Android's cloud
backup and device-to-device transfer. A profile is moved by its link, on
purpose.

The app has no analytics, no crash reporting and no network calls of its
own. What it sends is what the engine sends.

The engine's log is shown on the app's log screen, which keeps the last 500
lines in memory and nothing on disk. The same lines go to Android's system
log, where a developer's tools read them. Other apps cannot read that log,
and it is gone when the phone restarts; a bug report made on the phone
contains it. The lines name the profile, the chain in use, resolvers and
endpoints. Keys and tokens are not logged.

## Building

```sh
scripts/install-flutter.sh          # the Flutter SDK the app is built with; prints its bin directory
make android-check                  # flutter analyze and the app's tests
make android-apk                    # the engine (gomobile) and the APKs
```

`make android-apk` needs Go, the Android SDK and NDK (`ANDROID_HOME`,
`ANDROID_NDK_HOME`) and a JDK of version 17 or later. It binds package
`mobile` of the core for Android, from the core's source at the version
`go.mod` names, and builds the APKs into `app/build/app/outputs/flutter-apk/`,
one for each kind of processor. `scripts/android-release.sh v1.2.3` builds
them as a release does, signs them, asks each who signed it, and puts them in
`dist/` under a release's names. The `android` workflow runs it on every
change, and a release runs that same workflow and attaches the APKs.

To build on another version of the core, name it in `go.mod`
(`go get github.com/iprodev/novracore@v1.2.3`) and take what that core
answers (`make android-answers`).

The app's tests (`app/test`) run without a phone: the models, the state,
and the screens against a stand-in engine. That stand-in starts from what
the real engine answers. The core writes its answers down in
`mobile/testdata/api.json` and has a test that fails when they change;
`app/test/fixtures/api.json` is that file, `make android-check` refuses to
go on if it is not the one of the core in `go.mod`, and
`app/test/api_test.dart` has the app read it word for word.

`scripts/android-e2e.sh` runs the real APK on an emulator against a real
`novra-server` ([NovraServer](https://github.com/iprodev/NovraServer), at the version `go.mod` names): it
connects as the system starts an always-on VPN, checks
what the phone's applications get (through the tunnel, refused by a rule,
a name looked up through the tunnel), that the screen finds the engine,
that disconnecting gives the phone its traffic back, and that the tile in
the quick settings connects and disconnects. The `android` workflow runs it
on every change, on Android 14; in a release it runs on the APK that is
released.

That emulator is where the app has run so far. The question Android asks
before an app may be a VPN is answered ahead of time there, and the screens
are started but not touched: the screens' own tests are the ones without a
phone. Other versions of Android, and real phones, are still to be heard
from.

## Signing

Android installs an update only over an app signed with the same key, so
the app has one key, and every release is signed with it. The key's
certificate has the SHA-256

```
07d7319e4d168dca12800a2e750443cb817cbbce4a607faa76acfbc2c1ba10d4
```

which is also in `app/android/release-cert.sha256`. Anyone can ask an APK
who signed it, with the Android SDK's tool or, needing only Python (Termux
has it), with the script the releases themselves are checked with:

```sh
apksigner verify --print-certs Novra-arm64-v8a.apk
python3 scripts/apk-signer.py Novra-arm64-v8a.apk
```

An APK that names another certificate is not a release of this project.

The key itself is not in the repository. A release gets it from the
repository's secrets (Settings → Secrets and variables → Actions):

| Secret | What it is |
|--------|------------|
| `NOVRA_KEYSTORE_BASE64` | the keystore file, base64 |
| `NOVRA_KEYSTORE_PASSWORD` | the keystore's password |
| `NOVRA_KEY_PASSWORD` | the key's password |

The key is called `novra` in its keystore. That name is not a secret and is
not kept as one: GitHub strikes every secret's value out of the logs, and a
secret holding `novra` strikes out the project's own name.

A release whose secrets are missing, or hold a key with another
certificate, fails before anything is published: there is no release
signed with some other key. After signing, each APK's signature is checked
with `apksigner`, the APK is asked who signed it, and the answer has to be
that certificate.

Every other build, for a change or a pull request or a dry run of a release
in a repository without the secrets, is signed with a key made for that
build alone, by the same steps, and checked the same way. Such an APK
installs, but not over the released app.

The first release of the app, v0.14.0, was made before the project had its
key and under another application ID (`io.github.iprodev.novra`). To Android
it is a different app: it is not updated by later releases and has to be
uninstalled by hand.

Keep the keystore and its password somewhere safe and private, outside the
repository's secrets too: a secret cannot be read back. If the key is lost,
updates signed with a new key will not install over the app people already
have. If it leaks, someone else can sign an app that installs over it.

## What is not there yet

- Start at boot of its own: Android's "Always-on VPN" setting does it.

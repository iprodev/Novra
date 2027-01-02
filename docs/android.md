# Novra for Android

The app is the engine with a screen. The engine is the same Go code the
command line programs are built from, [Novra's core](https://github.com/iprodev/NovraCore), taken as a Go
module at the version `go.mod` names; the screen is Flutter; and between
them, and between the engine and Android, is a little Kotlin that does what
only an Android app can.

## How it fits together

```
 Flutter (app/lib)                      the screens, in seven languages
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
     │  Rtc               the WebView's WebRTC for the WebRTC ways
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

Android has one VPN at a time, and takes it from Novra when another app asks
for it, or when it is turned off in the phone's settings (`onRevoke`). Novra
then disconnects and does not connect again by itself: two apps would take it
from each other without end. Until the next connection the home page says under
the button what happened (`Taken.kt`): that another VPN has Novra's place, where
one is up, then or later (`TRANSPORT_VPN`; whose it is Android does not say),
else that Novra's VPN was turned off; with a button that opens the phone's VPN
settings. And each time it is disconnected the engine's log has a line that says
by whom: the app's button, the notification, the quick settings tile or the
phone (`by` of `engine.disconnect`).

## QR codes, and resolvers

A profile can be shown as a QR code, made in the app from its link
(package `qr`), for another phone to read. The code holds the link, keys
and all, so the app says so under it. The link, copied too, is a short one
since v0.79.0 (core v0.89.0): the same profile in about half the characters,
so that its code is read easily; apps before v0.79.0 cannot read it. A code is read with the camera, in
ZXing's own screen (`zxing-android-embedded`, Apache-2.0), or in a picture
the user picks, a screenshot sent in a messenger for instance, with ZXing's
reader on the phone; either way the link is then offered to be added, as
one pasted. A picture can also be shared with Novra from another app (and
so can a text with a `novra://` link in it): it is read the same way. ZXing
misses about one in forty codes as full as a server's, so a picture is looked
at upside down and in another size too, before it is said to have none. For
a WARP profile the code says that it is one device, which two phones
cannot use at once: another phone is to have a WARP profile of its own. The camera is asked for the first time a code is scanned, and
only for that; the picture is read where it is and goes nowhere.

For a profile with a DNS tunnel, "Find resolvers" asks the engine for a
search (`scan.start` with `keep`, in the
[control API](https://github.com/iprodev/NovraCore/blob/main/docs/control-api.md)):
from the network the phone is on, the user's own resolvers, the profile's
own and those of public lists are tried, a service at a time (Google,
Cloudflare and Quad9 are one service each at all their addresses, the
network's own resolvers one more), until twelve services are found (core
v0.70.0), and those that carry the tunnel are put first in the profile and
remembered for that network. The dialog shows how far it got and every
resolver it found, with its service, and can stop it (going back stops it
too); once it is over, a resolver of the user's own can be written in, to
be put among theirs and searched for again, and a button leads to
"Resolvers and record types". Each resolver tried sees the tunnel's domain,
which the dialog says.

Settings, "Resolvers and record types" (ریزالورها و نوع رکورد), shapes
every profile over DNS (`dns_tunnel` in the settings, core v0.35.0): the
user's own resolvers, asked beside each profile's own or instead of them;
the type of record the tunnel's answers come in — automatic (each resolver
in the roomiest of TXT, AAAA and A that it lets through, learned and
remembered for each network), or TXT, AAAA or A for all; and the resolvers
left out. While connected over DNS it lists the resolvers in use
(`engine.resolvers`, asked every 3 s while the screen shows): the record
type each is asked in, its round trip, its share of unanswered queries and
of all queries, its service where it has a name (Google, Cloudflare, Quad9,
the network's own), and whether it is set aside for not answering, or its
service is left alone for a while as one that banned the phone: one that
stopped answering while others answered (core v0.70.0), with the minutes
left. A switch
leaves one out, or lets it back in; the last one in use of a chain stays.
Resolvers added or left out are taken at once by the connection; the rest
from the next. A answers need a server of core v0.35.0 or later
(NovraServer v0.24.0); with an older one, automatic stays with TXT and AAAA
where it can.

A profile with more than one way has "Ways" (راه‌ها): a tap on a way turns
it on or off, and a way dragged by its handle (the dots beside its name)
goes elsewhere in the order; then the profile is written back
whole (`profiles.get`, then `profiles.put` with `replace`), so that an older
WARP profile can try MASQUE first without being made again. The engine then
forgets which way connected on each network (since core v0.28.0), so the
new order is what is tried; until then the way that had connected on a
network went first there whatever the order. A way turned off (`"off":
true` on its chain, core v0.29.0) is kept and not tried, and is left out of
what the profile's tile lists; the dialog keeps at least one on. A way is
named by what it is: the WARP exit, or how a Novra server is reached ("TLS,
as a web site", "DNS tunnel"), not by the relay above it.

## Ways through a CDN

Settings, Advanced, has two pages for the ways that go through a CDN.

"Clean IPs" (آی‌پی‌های تمیز): the user's own addresses of the CDN, which
every such way tries first, a search for more from the network the phone is
on (`cdn.scan`), and those the server gives for this network.

"How CDN/TLS ways begin" (شروع راه‌های CDN و TLS, core v0.83.0) is for a
network that
stops a connection by the name it shows: to the CDN, and from core v0.87.0 on
straight to a server over TLS too. Where the engine sees that, it
shows the network another name in the server's place, or marks a byte of the
name urgent, and keeps what gets through; nothing has to be set. The page
says what holds for the chosen server on this network, and where each part
comes from (`cdn.now`): set by the user, from the server (its panel's), or
what comes with the app. The names, how far a message with one goes to the CDN (TTL;
to the server itself it is always measured),
and the forms of the first message with their order are each changed by a
tap and taken back by "Back to automatic"; what the user sets goes before
what the server gives, and is `cdn` in the settings. Where the system
cannot send a message that only the network sees (Windows, macOS), the page
says so and has the forms alone.

## Where WARP is looked for

Settings, Advanced, "Where WARP is looked for" (جست‌وجوی WARP, core v0.84.0)
has the lists the engine goes through until a way to WARP carries
(`warp.now`): for each of WARP's tunnels the addresses and ports, for the one
over HTTP/2 the names a connection shows too, then the server a little is
downloaded from through the tunnel to see that it carries, the resolvers
that are asked through it, and where a device is registered. Each comes with
the app until the user puts their own in its place, by a tap, and is the
app's again by "Back to automatic"; what is set is `warp` in the settings.
No server, and no panel, gives any of it. Nothing has to be set: what carried
on a network is remembered for it.

## Languages, and the routing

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

Novra is not for one country, and its routing is one list (Settings,
Routing; `routing.dart`, `rules.dart`). The rules are looked at in order and
the first that fits decides; the last row, "Everything else", is the
routing's `default`. The simple routing shows each rule as what it is about
and what it does: a site and its subdomains (`domain_suffix`), a country
(`list` with its two-letter code: thirty where the internet is censored by
name, any other by its code, which the engine checks it has a list for with
`geo.info`), a ready list (`domain` with `geosite:`: ads, adult sites,
Telegram, WhatsApp, Instagram, YouTube, Google, X, Facebook, TikTok, Discord,
Signal, GitHub, ChatGPT, Netflix, Spotify), addresses (`ip`), the home
network (`list: private`) or torrents (`protocol: bittorrent`); and through
the tunnel, directly, blocked, or through another server (`outbound`, whose
chain the engine builds when a rule first needs it). Rules are added and
changed in a sheet, put in order by dragging, and a site written in is
checked against them (`routing.check`), which says the rule that decides.
A rule the simple routing cannot show (several kinds of thing at once, a
port, `keyword:` or `regexp:` names) is kept whole and edited in the
advanced routing: the routing section itself, as JSON, which the engine
checks (`routing.check` with the routing given) before it is saved. An Xray
or v2rayNG configuration, whole or its routing section, is brought into the
JSON there: each of its outbounds that goes through a tunnel (not `freedom`
or `blackhole`) can be sent through one of the user's servers, or the one
connected; the engine turns it into rules (`routing.import`, without
`apply`) and nothing is kept until it is saved. The apps that go through
the tunnel are chosen on the same page.

The app wrote the countries it sent directly, and the home network, in the
routing's `direct` before (up to 0.34.0); the engine looks at `direct` after
the rules, so on its first start the app puts them at the end of the rules
as rules of their own, and nothing is reached otherwise than before. A new
install, with no server yet and no routing, starts with two rules: the home
network and the sites of the country the phone's mobile network (else its
SIM) says it is in, directly, if the engine has a list for it; that is done
once.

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

The home screen is a ring: it says the state (and, connected, for how
long), and it is the button that changes it. Under it is the server, with
the way it is connected by, which a tap changes (a server chosen while one
is connected is connected in its place), and what the account has left.
Nothing else of the connection is on it: the way it takes, stage by stage,
what it carried (in powers of 1000, as servers count quotas), the ways kept
ready beside it, the speed test and the faster way are in "Details and
speed test". Why a connection failed is said in a sentence, with the log a
tap away; what the engine said is in the log. The servers are one line
each, with one button to add one (a link, a QR code by the camera or in a
picture, or a free WARP). The settings are in three groups: the language
and the routing; the ways kept to a Novra server; and the advanced (the DNS
tunnel's resolvers, the experiments), the log, and the version and its
update. Under the ways kept to a Novra server are also "Connections to the
server" (1 to 4, 2 unless chosen; `ways.lanes`): each a session over a
connection of its own, a new connection of an app going on the least busy,
so that a page does not wait behind a download on the same connection; and
"Renew connections" (on unless turned off; `ways.renew`): each connection
replaced by a new one every 20 to 40 minutes, or after 0.5 to 1.5 GB,
without a break, where the server is NovraServer 0.33 or later; and "Learn
each network's limit" (on unless turned off, here or, where it was not touched
here, by the server's owner in NovraPanel; `ways.learn`): where a network
stops each connection after so much, the next is made before that, or, where
it is only some dozens of packets, what is sent goes over many short ones,
which take as few packets to make as they can (core v0.100.0), and never
over SSH; and
"First packets over UDP" (nothing until something is written; `ways.firsts`):
what goes ahead of the packets of the ways over QUIC and of XHTTP over HTTP/3,
written as text, before what the server gives for the network the phone is on.
The look is light by day and the night's blue by night, as the phone is set.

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
off, and a new link is taken the next time the profile connects. Each
page is also fetched each time the app opens, unless "Update when the app
opens" is turned off in the subscriptions' settings (`subscriptions.on_open`,
on by itself since core v0.83.0).

## The fastest way

While connected, the engine measures how long each of the profile's ways to
a Novra server takes to be built, twenty seconds after connecting and every
thirty minutes, and keeps the fastest: one to the same server takes the
session over at once, with nothing open lost, and the fastest is tried
first on that network the next time.

A way over DNS is the last resort: it answers soon, its queries being
small, and carries little, so it is never taken for being fast. Connecting,
it is tried once every other way came to nothing, wherever it stands in the
list, or after ten seconds beside those that are being tried yet; connected, one is
made ready as soon as the other ways are in trouble, and carries what is asked
until one of them answers (core v0.99.0); and while it is in use, the other ways are tried
at once, and again after two minutes, four, and then every eight, the first
that works taking the connection over.

## A newer version

Settings, under About, has "Check for update": the engine asks GitHub for
the app's newest release (`releases.latest`), through the tunnel while
connected, where GitHub may be out of reach otherwise; when it is newer,
"Get it" opens the APK for the phone's processor in the browser.

The app asks by itself too, once a day, while it is on the screen and connected,
three seconds after connecting at the soonest. A newer version is told of on the home
page, for as long as there is a connection to get it through, in one line with "Get it"
and a cross: closed, that version is told of no more, and the next one is. Where no
answer comes nothing is said, and it is asked again an hour later at the soonest. The
computers' app does the same.

## How fast it is, and a faster way

Connected, the details offer "Speed test": it says first that it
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

With a Novra server of core v0.41.0 or later (NovraServer v0.29.0), the
engine also asks the server, once connected, which of its ways worked for
others on the same network: the same mobile network, the same provider
(the server finds it in a public list of networks), or the same country.
On a network where nothing has connected yet, the ways that worked best
for others are tried first; one that has connected there stays first.

With a Novra server of core v0.32.0 or later (NovraServer v0.21.0), a
change of network, or a way cut by a censor, does not end what is open: the
session goes on over the same way once the phone is back, or over the next
way the engine finds, and a download, a call or an SSH login carries on
after a pause. The server keeps a session for 3 minutes without a way, the
phone 2. WARP profiles and older servers start again as before.

## The WebView's WebRTC

A WebRTC way (core v0.54.0, NovraServer v0.40.0) is a data channel to a
server that answers as a media server in a video call does. The app opens
it with the phone's own browser: `Rtc.kt` keeps a WebView that is never
shown, with a page the engine gives (`Mobile.webRTCPage`, nothing from the
network), and hands the page a port. For each channel the engine posts the
page the answer its offer is to get (the server's address, ICE name and
password, and its certificate's fingerprint, from the link); the page makes
an `RTCPeerConnection` with one data channel, and data goes over the port,
the app only passing messages on. Every packet is then Chrome's (the
WebView's, as up to date as the phone keeps it): its ICE checks, its DTLS
hello, its SCTP. Where there is no WebView, or its page does not load, the
engine sets the channel up itself, as Chrome 158 does; so too where nobody
ever updated the phone's WebView and it can open none: Android 7's own
(Chrome 52) has no WebRTC, which the app asks it, and Android 11's (Chrome
83) finds no address of the phone, which the page tells the engine from core
v0.110.0 on. *Settings*, *Ways to
the Novra server*, *WebRTC with the phone's browser* turns it off
(`ways.browser: "off"`).

A WebRTC way can also go through a TURN relay (core v0.55.0, NovraServer
v0.41.0): the server's own, another server's, Cloudflare's or another
service's, each a way of its own in the link ("WebRTC, as a video call
(through a relay)"). The engine gives the page the relays with the answer,
and the peer connection uses them alone (`iceTransportPolicy: "relay"`),
as a video call's would; without a WebView the engine's own TURN client
allocates as Chrome's does.

## The XHTTP ways' requests

They are the engine's own. Until app v0.73.0 some were made
with Chrome's network stack, built into the app (Cronet), which gives nobody its
sockets: what the ways through a CDN send ahead of their first message, or in it
(*How CDN/TLS ways begin*, above), and what goes ahead of HTTP/3, need them. The app
calls XHTTP ways by what they speak: HTTP/2 (with the form of its handshake), HTTP/3
(with a STUN request first, a DNS query, or neither), and HTTP for the one without TLS.

## What the app keeps, and where

Profiles, settings and the memory of which way connected are files in the
app's own directory (`files/novra`), the same store `novra` and `novrad`
use. Profiles hold keys: the app's data is left out of Android's cloud
backup and device-to-device transfer. A profile is moved by its link, on
purpose.

The app has no analytics, no crash reporting and no network calls of its
own. What it sends is what the engine sends. Once connected to a Novra
server, the engine tells that server alone how the server's ways did:
which it tried, which connected and how soon, why the others did not in a
word, and the mobile network the phone is on by its codes (`432-11`). The
server keeps the country it came from, not the address. The settings'
"Send connection reports" turns it off.

The engine's log is shown on the app's log screen, which keeps the last 500
lines in memory and nothing on disk. The same lines go to Android's system
log, where a developer's tools read them. Other apps cannot read that log,
and it is gone when the phone restarts; a bug report made on the phone
contains it. The lines name the profile and the chain in use; every address
and name in them is replaced by a tag (`ip-3f2a`, `host-9c01`), the same
within one run, so that a log can be shared. Keys and tokens are not logged.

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
them as a release has them, signs them with a key made for that build, asks
each who signed it, and puts them in `dist/` under a release's names. The
`android` workflow runs it for every pull request, and a release takes the APKs
it tested ([Releasing](#releasing)).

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
that disconnecting gives the phone its traffic back, that the tile in
the quick settings connects and disconnects, and what the log and the screen
say once Novra was disconnected from the app, the notification, the tile, the
phone's settings, or by another VPN (`scripts/other-vpn`). The `android` workflow runs it
for every pull request, on Android 14, and what it ran is what a release
carries.

That emulator is where the app has run so far. The question Android asks
before an app may be a VPN is answered ahead of time there, and of the screens
little but the button is touched: the screens' own tests are the ones without a
phone. Other versions of Android, and real phones, are still to be heard
from.

## Releasing

A release is what a pull request built and tested; nothing is built again.

1. The pull request that is to be released raises the version in `VERSION`.
   The workflows `android`, `desktop` and `linux` build the app as that version,
   for every system, and test it.
2. Once it is merged, run the workflow `release` on `main`. It takes the files
   that were tested, signs the APKs with the project's key, makes the tag and
   publishes. With `dry_run` it does all but the last two.

Nothing runs on `main` in between: its content is what the pull request's runs
tested (`release` compares the two, the commit's tree). Where it is not, because
`main` went on after they ran, or where a part of them failed or is more than
two weeks old, `release` builds and tests that part first.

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

No build is given the key. Every one is signed with a key made for it alone:
such an APK installs, but not over the released app. A release signs the APKs
that were tested with the project's key in its place
(`scripts/android-sign.sh`), and checks that nothing else in them changed, that
the signature holds (`apksigner`), and that the APK, asked who signed it, names
that certificate. Where the secrets are missing, or hold a key with another
certificate, it fails before anything is published: there is no release signed
with some other key.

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

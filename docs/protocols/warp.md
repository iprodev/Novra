# Cloudflare WARP as an exit

This is what Novra knows and does about WARP, and how sure each part is.
Cloudflare publishes none of it; it comes from what WARP's own clients are
seen to do and from clients others have written.

Novra is built where Cloudflare cannot be reached for this, so everything
here is tested against stand-ins: a stand-in API, a real WireGuard peer that
behaves like a WARP endpoint as described here, and a real HTTP/3 server set
up the same way. What has been run against Cloudflare was run by a user, in
December 2026 from one network in Sweden: registration, the WireGuard tunnel
(handshake, and pages fetched through it with Cloudflare reporting
`warp=on`), and the MASQUE tunnel over HTTP/3, each with a device of its
own. Moving one device between the two tunnels, below, has not been run
there yet.

## Registration

| | |
|---|---|
| API | `https://api.cloudflareclient.com` |
| Version in the path | `v0a4471` |
| Headers | `User-Agent: WARP for Android`, `CF-Client-Version: a-6.35-4471`, `Content-Type: application/json; charset=UTF-8` |
| TLS | 1.2 only. The API is known to turn away handshakes unlike its own client's, and TLS 1.2 is what has kept working for third-party clients. Unverified from here. |

Cloudflare's newer clients call the same API as `api.devices.cloudflare.com`;
`novra warp register -api URL` can name it.

**Create a device:** `POST /v0a4471/reg`

```json
{
  "key": "<WireGuard public key, base64>",
  "install_id": "", "fcm_token": "",
  "tos": "2026-12-05T18:00:00.000Z",
  "model": "PC", "serial_number": "<16 hex digits>", "os_version": "",
  "key_type": "curve25519", "tunnel_type": "wireguard",
  "locale": "en_US"
}
```

`tos` is the time the terms of service were accepted: registering accepts
them.

The answer, as far as Novra reads it:

```json
{
  "id": "<device ID>", "token": "<bearer token>",
  "config": {
    "client_id": "<3 bytes, base64>",
    "peers": [{ "public_key": "<base64>",
                "endpoint": { "v4": "162.159.192.5:0", "v6": "[…]:0", "host": "engage.cloudflareclient.com:2408" } }],
    "interface": { "addresses": { "v4": "172.16.0.2", "v6": "2606:4700:110:…" } }
  }
}
```

The endpoint addresses come with port 0; the port is 2408 (others that WARP
listens on include 500, 1701 and 4500).

**Turn WARP on:** `PATCH /v0a4471/reg/<device ID>` with
`Authorization: Bearer <token>` and `{"warp_enabled": true}`.

Registration is rate limited per address. A device is registered once and
kept: `novra warp register` prints a link that holds it.

## One device, two tunnels

WARP speaks two tunnels, WireGuard and MASQUE, and a device has a key for
each. **Cloudflare knows a device by one key at a time**: the one it was
last given, for the tunnel it was given for. The other tunnel's endpoints
turn the device away until its key is enrolled again.

| | |
|---|---|
| To MASQUE | `PATCH /v0a4471/reg/<device ID>` with `{"key": "<P-256 public key, SubjectPublicKeyInfo DER, base64>", "key_type": "secp256r1", "tunnel_type": "masque"}` |
| To WireGuard | the same with `{"key": "<WireGuard public key, base64>", "key_type": "curve25519", "tunnel_type": "wireguard"}` |
| Which is it on | `GET /v0a4471/reg/<device ID>`: the peer's `public_key` is a key in PEM for a device on MASQUE and a WireGuard key otherwise |

All three take `Authorization: Bearer <token>`.

`novra warp register` registers one device and prints one link for it, with
a chain for each tunnel: WireGuard first, MASQUE second, or the other way
round with `-masque`. It enrols the MASQUE key once, to learn where the
MASQUE endpoint is and which key it presents, and then brings the device
back to the tunnel the link tries first. Both exits in the link carry the
device's ID and token (the `device` option), and with them each looks after
itself:

- **`warp-wg`** waits 3 s for the first handshake. If none has come it asks
  the API which tunnel the device is on, while it goes on waiting. A device
  on MASQUE is brought back to WireGuard, and the handshake then has its
  whole 15 s again. WireGuard itself does not say why no handshake comes, so
  this is the only way to tell a device on the other tunnel from an endpoint
  out of reach.
- **`warp-masque`** has the API enrol its key whenever the endpoint answers
  with anything but a tunnel (the alert that ends the handshake for a key
  it does not know, a status, a key that is not pinned, a connection closed
  three times running), and tries again. The API's answer names the key the
  endpoints present, so this also brings a link with an old pin up to date
  for as long as the exit lives. An endpoint that does not answer at all
  costs no request.
- **`novra warp scan`** brings the device to WireGuard before it probes,
  for the same reason: endpoints answer the handshake of a key they know.

The API is reached the way the endpoint is: straight, or through the tunnel
a link puts WARP on.

What follows from one key at a time:

- Only one of the two tunnels works at any moment, and going from one to
  the other takes a request to the API, which must be reachable then.
- A link has no memory between starts. Where the tunnel it tries first is
  blocked and the other is not, every start moves the device twice: once
  when the first exit asks for it and gets nowhere, once when the second
  takes it back. A link registered for the tunnel that works (`-masque`, or
  not) avoids that.
- A link made before this (v0.8 and earlier) has one exit and no `device`
  option. It works as it did, and cannot move its device.

Not known, and coped with: the API can refuse a key as invalid (error code
1001), and it is not known when; another client answers that by making a
new key. If the API refuses a link's MASQUE key, `warp-masque` enrols a new
one and uses it until it is closed. Enrolling a WireGuard key again is what
another client does on every switch back.

## The WireGuard tunnel

Ordinary WireGuard to the peer above, with these particulars:

- **Reserved bytes.** Bytes 1 to 3 of every WireGuard message, zero in
  WireGuard itself, carry the three bytes of `client_id`. The endpoint may
  send bytes of its own there; they are cleared before WireGuard sees a
  message. Consumer WARP is reported to work without them, but they are
  always sent.
- **Addresses inside the tunnel** are the two from the answer. MTU 1280.
- **Allowed IPs** are everything. Names are looked up inside the tunnel, at
  1.1.1.1.
- A keepalive every 25 seconds.

In a profile:

```json
{ "exit": { "type": "warp-wg",
            "private_key": "<base64>", "peer_public_key": "<base64>",
            "endpoint": "162.159.192.5:2408",
            "addresses": ["172.16.0.2", "2606:4700:110:…"],
            "reserved": [1, 2, 3] },
  "carrier": { "type": "direct" } }
```

## WARP where only DNS gets out

WireGuard's messages are datagrams, and the relay exit carries datagrams
(command 2). So the WireGuard exit can sit on top of a DNS tunnel:

```json
{ "exit": { "type": "warp-wg", … },
  "via": [{ "type": "relay" }],
  "session": { "type": "noise-kcp", … },
  "wire": { "type": "dns", … },
  "carrier": { "type": "dns", … } }
```

The Novra server then sees only WireGuard to Cloudflare, and the address
the world sees is Cloudflare's. `novra warp register -over LINK` makes such
a link from the link of a DNS tunnel, and registers through that tunnel.
WireGuard here rides a reliable stream, which is slower than UDP and
degrades badly under loss; it is the path of last resort.

## Finding endpoints that answer

Many of WARP's endpoints are blocked in censored networks, and which ones
differs between networks and over time. `novra warp scan <link>` finds
endpoints that answer the device of a WARP link:

- **Where it looks.** By default a random sample of what Cloudflare's
  firewall documentation gives for WARP over WireGuard: `162.159.192.0/24`
  (the consumer service) and `162.159.193.0/24` (Zero Trust), on UDP 2408
  and the fallback ports 500, 1701 and 4500. Other candidates can be given
  in a file. Whether a consumer device is accepted throughout both ranges is
  not known; the scan tells.
- **How it asks.** One WireGuard handshake initiation per endpoint, built by
  hand (Noise IKpsk2, WireGuard's prologue, message layout and MAC1) with
  the link's reserved bytes. An endpoint counts only if its response
  verifies, which takes the peer's private key and an endpoint that knows
  the device. No tunnel is set up.
- **Pacing.** Probes start 30 ms apart: a WireGuard responder ignores
  handshakes from one peer within 20 ms of the last, and endpoints may share
  what they remember of a device.
- **Timestamps** are rounded down the way WireGuard rounds them, so a probe
  never looks newer than a tunnel started right after.

This is verified against a real WireGuard implementation, not against
Cloudflare. And a handshake that verifies is not proof that data passes: a
censor may let handshakes through and drop what follows. The scan does not
yet send data through a tunnel to each endpoint it reports.

## MASQUE

WARP's newer clients tunnel IP packets over HTTP/3 instead of WireGuard. It
is close to CONNECT-IP (RFC 9484) but not the same. What follows is taken
from two clients others have written and report working: one in Rust on
Cloudflare's own QUIC library, one in Go on the QUIC library Novra uses.
Where the two differ, both forms evidently work, and Novra sends what the Go
one sends. The `warp-masque` exit is tested against stand-ins built from this page,
and has been reported to connect to Cloudflare.

**A second key.** A device that uses MASQUE has an ECDSA P-256 key besides
its WireGuard key, enrolled as [above](#one-device-two-tunnels). The answer
to the enrolment has the same shape as a registration's, with two
differences that matter: the peer's `endpoint` is the MASQUE endpoint (with
port 0, as always), and the peer's `public_key` is the endpoint's public key
in PEM rather than a WireGuard key. Where the enrolment at registration
fails, the link names the endpoint WARP's clients go to when they are told
nothing, `162.159.198.1`.

**The endpoint.** UDP port 443 at the address the API gives. Cloudflare
documents `162.159.197.0/24` and `2606:4700:102::/48` for MASQUE, with
fallback ports 500, 1701, 4500, 4443, 8443 and 8095.

**QUIC.** Version 1 with datagrams (RFC 9221).

- The client uses connection IDs of 20 bytes. The endpoints have been seen
  to close connections of clients that use none, with `PROTOCOL_VIOLATION`.
- They have also been seen to close an attempt that is in order now and
  then. Novra makes up to three when the endpoint closes the connection or
  the request without a verdict; a TLS alert or an HTTP status is a verdict
  and is not tried again.
- Packets are 1350 bytes at most and that size is not probed: a packet of
  the tunnel's MTU needs 1326, and the exit cannot ask the stage below what
  the path takes. A path that takes less cannot carry the tunnel.
- Keep-alive every 20 s, idle timeout 2 min.

**TLS, inside QUIC.**

- ALPN `h3`. The WARP client sends the server name
  `consumer-masque.cloudflareclient.com`; the `sni` option sends another.
- The client presents a certificate it makes itself from its P-256 key:
  X.509 v3, serial 0, empty subject and issuer, signed with ECDSA-SHA256.
  That is how the endpoint knows the device. A key it does not know is
  said to end the handshake with the alert `access_denied`, or the request
  with status 401 or 403.
- The endpoint presents a self-signed certificate
  (`masque.cloudflareclient.com`) that no authority vouches for. Clients pin
  its key instead. Two keys are known to be served, by the SHA-256 of their
  SubjectPublicKeyInfo:
  `eb591b36ab26ba617e98371918c10bcdeae3742db6e76543f94be524dce1d555` and
  `2a38b69b256696c09a11fbf1474fe3902363633ab00dd9c297b2de649b72d72e`.
  Novra accepts those two and the key the API named at enrolment, which
  `novra warp register` writes into the link as `pins`. When the key
  presented is none of them, the error gives its hash.

**HTTP/3.** Novra speaks the little of it the tunnel needs on QUIC streams
directly (`internal/masque`), because of one way the endpoints depart from
the RFCs: their SETTINGS do not announce extended CONNECT (RFC 9220), and an
HTTP/3 client rightly refuses to send such a request to a server that has
not. Nothing the client does depends on the endpoint's SETTINGS; they are
logged at debug level.

The client opens its control stream with SETTINGS that carry the largest
header section it reads (`0x06` = 65536) and HTTP datagrams under both the
standard identifier (`0x33` = 1) and the draft one (`0x276` = 1), which
WARP's client still sends. It opens no QPACK streams and uses the static
table alone. The tunnel is one extended CONNECT request, with exactly these
fields in this order:

```
:authority = cloudflareaccess.com
:method = CONNECT
:path = /
:scheme = https
:protocol = cf-connect-ip
capsule-protocol = ?1
```

There is no `user-agent`. (WARP's client is said to send an empty one; the
Rust client sends it empty, the Go one's HTTP library leaves an empty one
out, and both get their tunnel.)

A 200 answer opens the tunnel. The request's stream stays open for as long
as the tunnel; when the endpoint ends it, or the connection, the tunnel is
over and Novra opens another, after 1 s and then twice as long each time
that fails, up to 30 s.

**Packets.** Each IP packet is one HTTP datagram on the request stream
(RFC 9297): the quarter stream ID, then context ID 0, then the packet.
Datagrams of other streams or contexts are dropped. MTU 1280.

**Addresses.** The device's addresses inside the tunnel are the ones the
API gave. Capsules on the request stream are read and passed over; if the
endpoint sends `ADDRESS_ASSIGN` with addresses the device does not use,
Novra logs a warning and goes on with the API's.

**Does it carry anything?** An endpoint can accept the tunnel and then drop
every packet. After opening the first tunnel Novra asks a resolver inside it
(the first of `dns`, by default `1.1.1.1`) a question every 700 ms and wants
one answer within 10 s; without one, connecting fails and says so.

**Over HTTP/2.** The same tunnel exists over TCP, with packets as DATAGRAM
capsules on the request stream, for networks that drop QUIC. Not looked at
closely yet.

## Not yet

- **MASQUE over HTTP/2**, a scan for MASQUE endpoints, and MASQUE to an
  endpoint's IPv6 address (enrolment takes the IPv4 one).
- **WARP+ licences and Zero Trust** teams.

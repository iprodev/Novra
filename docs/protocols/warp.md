# Cloudflare WARP as an exit

This is what Novra knows and does about WARP, and how sure each part is.
Cloudflare publishes none of it; it comes from what WARP's own clients are
seen to do and from clients others have written. Nothing here has been run
against Cloudflare from the environment Novra is built in: the registration
below is tested against a stand-in API, and the tunnel against a real
WireGuard peer that behaves like a WARP endpoint as described here.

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

## Not yet

- **MASQUE** (`warp-masque`): the tunnel WARP's newer clients use, over
  HTTP/3 or HTTP/2, with a device key of type `secp256r1` and
  `tunnel_type: masque`. Planned for M3b.
- **Endpoint scanning**: many WARP endpoints are blocked in censored
  networks; finding ones that answer is planned with the edge scanner.
- **WARP+ licences and Zero Trust** teams.

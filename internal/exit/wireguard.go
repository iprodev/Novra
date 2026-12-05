// SPDX-License-Identifier: AGPL-3.0-or-later

package exit

import (
	"context"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"log/slog"
	"net"
	"net/netip"
	"strings"
	"time"

	"golang.zx2c4.com/wireguard/device"
	"golang.zx2c4.com/wireguard/tun/netstack"

	"github.com/iprodev/novra/internal/transport"
)

// WarpWGName is the name of the WireGuard exit in profiles.
const WarpWGName = "warp-wg"

// WarpWGSpec registers the WireGuard exit: a WireGuard tunnel to a peer
// such as a Cloudflare WARP endpoint, run entirely in this process. The
// stage below only has to carry datagrams to the peer; a network stack in
// user space turns the IP packets of the tunnel back into the streams and
// datagrams asked for.
var WarpWGSpec = transport.Spec{
	Kind:     transport.KindExit,
	Name:     WarpWGName,
	Requires: transport.CapDatagram,
	Provides: transport.CapStream | transport.CapDatagram,
	New:      newWireGuard,
}

const (
	// wireGuardKeySize is the size of WireGuard's keys.
	wireGuardKeySize = 32
	// defaultWireGuardMTU is the MTU WARP uses inside its tunnel, and the
	// smallest IPv6 allows.
	defaultWireGuardMTU = 1280
	maxWireGuardMTU     = 1420
	// wireGuardKeepalive keeps the path open through NATs and, over a
	// tunnel that polls, keeps answers coming.
	wireGuardKeepalive = 25 * time.Second
	// handshakePoll is how often Warm looks for the first handshake, and
	// wireGuardHandshakeTimeout how long it waits for it: WireGuard tries
	// again every five seconds, so this is three tries.
	handshakePoll             = 50 * time.Millisecond
	wireGuardHandshakeTimeout = 15 * time.Second
)

// defaultWireGuardDNS are the resolvers used inside the tunnel for names
// to connect to.
var defaultWireGuardDNS = []string{"1.1.1.1", "1.0.0.1", "2606:4700:4700::1111"}

type wireGuardOptions struct {
	// PrivateKey and PeerPublicKey are in base64, as WireGuard writes
	// keys.
	PrivateKey    string `json:"private_key"`
	PeerPublicKey string `json:"peer_public_key"`
	// Endpoint is the peer's host:port.
	Endpoint string `json:"endpoint"`
	// Addresses are this device's addresses inside the tunnel.
	Addresses []string `json:"addresses"`
	// Reserved, if given, are the three bytes WARP puts in the reserved
	// field of every WireGuard message to tell its clients apart.
	Reserved []int `json:"reserved"`
	// DNS are the resolvers used inside the tunnel (default
	// Cloudflare's).
	DNS []string `json:"dns"`
	// MTU of the tunnel (default 1280).
	MTU int `json:"mtu"`
}

// wireGuard is the WireGuard exit stage.
type wireGuard struct {
	dev      *device.Device
	net      *netstack.Net
	endpoint transport.Address
}

func newWireGuard(_ context.Context, env transport.Env, below transport.Stage, raw json.RawMessage) (transport.Stage, error) {
	dialer, ok := below.(transport.PacketDialer)
	if !ok || !below.Capabilities().Has(transport.CapDatagram) {
		return nil, fmt.Errorf("exit %s: stage below (%T) carries no datagrams", WarpWGName, below)
	}
	var opts wireGuardOptions
	if err := transport.DecodeOptions(raw, &opts); err != nil {
		return nil, err
	}
	bad := func(format string, args ...any) error {
		return fmt.Errorf("%w: exit %s: %s", transport.ErrBadOptions, WarpWGName, fmt.Sprintf(format, args...))
	}

	private, err := wireGuardKey(opts.PrivateKey)
	if err != nil {
		return nil, bad("private_key: %v", err)
	}
	public, err := wireGuardKey(opts.PeerPublicKey)
	if err != nil {
		return nil, bad("peer_public_key: %v", err)
	}
	endpoint, err := transport.ParseAddress(opts.Endpoint)
	if err != nil {
		return nil, bad("endpoint: %v", err)
	}
	addresses, err := parseIPs(opts.Addresses)
	if err != nil || len(addresses) == 0 {
		return nil, bad("addresses: want at least one IP address")
	}
	dns := opts.DNS
	if len(dns) == 0 {
		dns = defaultWireGuardDNS
	}
	resolvers, err := parseIPs(dns)
	if err != nil {
		return nil, bad("dns: %v", err)
	}
	var reserved [3]byte
	switch len(opts.Reserved) {
	case 0:
	case 3:
		for i, v := range opts.Reserved {
			if v < 0 || v > 255 {
				return nil, bad("reserved: want three bytes")
			}
			reserved[i] = byte(v)
		}
	default:
		return nil, bad("reserved: want three bytes")
	}
	mtu := opts.MTU
	if mtu == 0 {
		mtu = defaultWireGuardMTU
	}
	if mtu < defaultWireGuardMTU || mtu > maxWireGuardMTU {
		return nil, bad("mtu: want %d to %d", defaultWireGuardMTU, maxWireGuardMTU)
	}

	log := env.Logger
	if log == nil {
		log = slog.New(slog.DiscardHandler)
	}
	log = log.With("component", WarpWGName)

	tun, stack, err := netstack.CreateNetTUN(addresses, resolvers, mtu)
	if err != nil {
		return nil, fmt.Errorf("exit %s: %w", WarpWGName, err)
	}
	bind := newLinkBind(func(ctx context.Context) (net.PacketConn, error) {
		return dialer.DialPacket(ctx, endpoint)
	}, endpoint.String(), reserved, log)
	dev := device.NewDevice(tun, bind, &device.Logger{
		Verbosef: func(format string, args ...any) { log.Debug(fmt.Sprintf(format, args...)) },
		Errorf:   func(format string, args ...any) { log.Warn(fmt.Sprintf(format, args...)) },
	})

	var conf strings.Builder
	fmt.Fprintf(&conf, "private_key=%s\n", hex.EncodeToString(private))
	fmt.Fprintf(&conf, "public_key=%s\n", hex.EncodeToString(public))
	fmt.Fprintf(&conf, "endpoint=%s\n", endpoint)
	fmt.Fprintf(&conf, "persistent_keepalive_interval=%d\n", int(wireGuardKeepalive.Seconds()))
	conf.WriteString("allowed_ip=0.0.0.0/0\nallowed_ip=::/0\n")
	if err := dev.IpcSet(conf.String()); err != nil {
		dev.Close()
		return nil, fmt.Errorf("exit %s: %w", WarpWGName, err)
	}
	// Up opens the path to the peer through the stage below.
	if err := dev.Up(); err != nil {
		dev.Close()
		return nil, fmt.Errorf("exit %s: reaching %s: %w", WarpWGName, endpoint, err)
	}
	return &wireGuard{dev: dev, net: stack, endpoint: endpoint}, nil
}

// wireGuardKey decodes a key written the way WireGuard writes them.
func wireGuardKey(s string) ([]byte, error) {
	key, err := base64.StdEncoding.DecodeString(s)
	if err != nil || len(key) != wireGuardKeySize {
		return nil, fmt.Errorf("want %d bytes in base64", wireGuardKeySize)
	}
	return key, nil
}

func parseIPs(list []string) ([]netip.Addr, error) {
	out := make([]netip.Addr, 0, len(list))
	for _, s := range list {
		ip, err := netip.ParseAddr(s)
		if err != nil {
			return nil, fmt.Errorf("%q is not an IP address", s)
		}
		out = append(out, ip)
	}
	return out, nil
}

func (w *wireGuard) Name() string { return WarpWGName }

func (w *wireGuard) Capabilities() transport.Capability {
	return transport.CapStream | transport.CapDatagram
}

// Close ends the tunnel and everything dialled through it.
func (w *wireGuard) Close() error {
	w.dev.Close()
	return nil
}

// Warm waits for the first handshake with the peer, which proves the keys
// and the path. The keepalive set on the peer starts it.
func (w *wireGuard) Warm(ctx context.Context) error {
	ctx, cancel := context.WithTimeout(ctx, wireGuardHandshakeTimeout)
	defer cancel()
	t := time.NewTicker(handshakePoll)
	defer t.Stop()
	for {
		state, err := w.dev.IpcGet()
		if err != nil {
			return err
		}
		for _, line := range strings.Split(state, "\n") {
			if v, ok := strings.CutPrefix(line, "last_handshake_time_sec="); ok && v != "0" {
				return nil
			}
		}
		select {
		case <-t.C:
		case <-ctx.Done():
			return fmt.Errorf("exit %s: no handshake with %s: %w", WarpWGName, w.endpoint, ctx.Err())
		}
	}
}

// DialStream connects to dst over TCP from inside the tunnel. A name is
// looked up inside the tunnel too.
func (w *wireGuard) DialStream(ctx context.Context, dst transport.Address) (net.Conn, error) {
	return w.net.DialContext(ctx, "tcp", dst.String())
}

// DialPacket opens a UDP socket inside the tunnel, connected to dst.
func (w *wireGuard) DialPacket(ctx context.Context, dst transport.Address) (net.PacketConn, error) {
	conn, err := w.net.DialContext(ctx, "udp", dst.String())
	if err != nil {
		return nil, err
	}
	return transport.ConnectedPacketConn(conn), nil
}

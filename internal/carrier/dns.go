// SPDX-License-Identifier: AGPL-3.0-or-later

// Package carrier holds the bottom stages of a chain: the ones that put
// bytes on the real network.
package carrier

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net"
	"net/netip"
	"strings"
	"sync/atomic"
	"time"

	"github.com/iprodev/novra/internal/transport"
)

// DNSName is the name of the DNS carrier in profiles.
const DNSName = "dns"

// DNSSpec registers the DNS carrier: a link that sends DNS messages to a
// set of recursive resolvers.
var DNSSpec = transport.Spec{
	Kind:     transport.KindCarrier,
	Name:     DNSName,
	Provides: transport.CapLink,
	New:      newDNS,
}

// ErrBadResolver is returned for resolver addresses this build cannot use.
var ErrBadResolver = errors.New("carrier: invalid resolver")

type dnsOptions struct {
	Resolvers []string `json:"resolvers"`
}

// DNS is the DNS carrier stage.
type DNS struct {
	resolvers []netip.AddrPort
}

func newDNS(_ context.Context, _ transport.Env, _ transport.Stage, raw json.RawMessage) (transport.Stage, error) {
	var opts dnsOptions
	if err := transport.DecodeOptions(raw, &opts); err != nil {
		return nil, err
	}
	return NewDNS(opts.Resolvers)
}

// NewDNS returns a DNS carrier for resolvers given as "udp://IP:port",
// "IP:port" or a bare IP (port 53).
func NewDNS(resolvers []string) (*DNS, error) {
	if len(resolvers) == 0 {
		return nil, fmt.Errorf("%w: no resolvers", ErrBadResolver)
	}
	d := &DNS{}
	for _, r := range resolvers {
		ap, err := parseResolver(r)
		if err != nil {
			return nil, err
		}
		d.resolvers = append(d.resolvers, ap)
	}
	return d, nil
}

func parseResolver(s string) (netip.AddrPort, error) {
	rest := s
	if scheme, after, ok := strings.Cut(s, "://"); ok {
		if scheme != "udp" {
			return netip.AddrPort{}, fmt.Errorf("%w: %q: only udp:// resolvers are supported in this version", ErrBadResolver, s)
		}
		rest = after
	}
	if ip, err := netip.ParseAddr(rest); err == nil {
		return netip.AddrPortFrom(ip.Unmap(), 53), nil
	}
	ap, err := netip.ParseAddrPort(rest)
	if err != nil || ap.Port() == 0 {
		return netip.AddrPort{}, fmt.Errorf("%w: %q: want an IP address and optional port", ErrBadResolver, s)
	}
	return netip.AddrPortFrom(ap.Addr().Unmap(), ap.Port()), nil
}

func (d *DNS) Name() string                       { return DNSName }
func (d *DNS) Capabilities() transport.Capability { return transport.CapLink }
func (d *DNS) Close() error                       { return nil }

// OpenLink opens a UDP socket that sends each written message to the next
// resolver in turn and returns responses from any of them. Datagrams from
// other sources are ignored.
func (d *DNS) OpenLink(_ context.Context) (net.PacketConn, error) {
	conn, err := net.ListenUDP("udp", nil)
	if err != nil {
		return nil, err
	}
	allowed := make(map[netip.AddrPort]bool, len(d.resolvers))
	for _, r := range d.resolvers {
		allowed[r] = true
	}
	return &resolverLink{conn: conn, resolvers: d.resolvers, allowed: allowed}, nil
}

// resolverLink is the link returned by DNS.OpenLink.
type resolverLink struct {
	conn      *net.UDPConn
	resolvers []netip.AddrPort
	allowed   map[netip.AddrPort]bool
	next      atomic.Uint32
}

func (l *resolverLink) WriteTo(p []byte, _ net.Addr) (int, error) {
	i := l.next.Add(1) - 1
	return l.conn.WriteToUDPAddrPort(p, l.resolvers[int(i)%len(l.resolvers)])
}

func (l *resolverLink) ReadFrom(p []byte) (int, net.Addr, error) {
	for {
		n, from, err := l.conn.ReadFromUDPAddrPort(p)
		if err != nil {
			return 0, nil, err
		}
		if l.allowed[netip.AddrPortFrom(from.Addr().Unmap(), from.Port())] {
			return n, transport.PeerAddr{}, nil
		}
	}
}

func (l *resolverLink) Close() error                       { return l.conn.Close() }
func (l *resolverLink) LocalAddr() net.Addr                { return l.conn.LocalAddr() }
func (l *resolverLink) SetDeadline(t time.Time) error      { return l.conn.SetDeadline(t) }
func (l *resolverLink) SetReadDeadline(t time.Time) error  { return l.conn.SetReadDeadline(t) }
func (l *resolverLink) SetWriteDeadline(t time.Time) error { return l.conn.SetWriteDeadline(t) }

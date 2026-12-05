// SPDX-License-Identifier: AGPL-3.0-or-later

// Package carrier holds the bottom stages of a chain: the ones that put
// bytes on the real network.
package carrier

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"net/netip"
	"strings"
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
	// Fanout sends every query to this many resolvers at once (default 1).
	// More costs bandwidth but rides out lossy or flaky resolvers.
	Fanout int `json:"fanout"`
	// TimeoutMS is how long a query waits for its answer (default 5000).
	TimeoutMS int `json:"timeout_ms"`
}

// DNS is the DNS carrier stage.
type DNS struct {
	resolvers []netip.AddrPort
	fanout    int
	timeout   time.Duration
	log       *slog.Logger
}

func newDNS(_ context.Context, env transport.Env, _ transport.Stage, raw json.RawMessage) (transport.Stage, error) {
	var opts dnsOptions
	if err := transport.DecodeOptions(raw, &opts); err != nil {
		return nil, err
	}
	d, err := NewDNS(opts.Resolvers)
	if err != nil {
		return nil, err
	}
	if opts.Fanout < 0 || opts.TimeoutMS < 0 {
		return nil, fmt.Errorf("%w: fanout and timeout_ms must not be negative", transport.ErrBadOptions)
	}
	if opts.Fanout > 0 {
		d.fanout = opts.Fanout
	}
	if opts.TimeoutMS > 0 {
		d.timeout = time.Duration(opts.TimeoutMS) * time.Millisecond
	}
	if env.Logger != nil {
		d.log = env.Logger.With("component", "carrier")
	}
	return d, nil
}

// NewDNS returns a DNS carrier for resolvers given as "udp://IP:port",
// "IP:port" or a bare IP (port 53). Duplicates are removed.
func NewDNS(resolvers []string) (*DNS, error) {
	if len(resolvers) == 0 {
		return nil, fmt.Errorf("%w: no resolvers", ErrBadResolver)
	}
	d := &DNS{fanout: 1, timeout: defaultQueryTimeout, log: slog.New(slog.DiscardHandler)}
	seen := make(map[netip.AddrPort]bool)
	for _, r := range resolvers {
		ap, err := ParseResolver(r)
		if err != nil {
			return nil, err
		}
		if !seen[ap] {
			seen[ap] = true
			d.resolvers = append(d.resolvers, ap)
		}
	}
	return d, nil
}

// ParseResolver parses a resolver address: "udp://IP:port", "IP:port" or a
// bare IP, which means port 53.
func ParseResolver(s string) (netip.AddrPort, error) {
	rest := strings.TrimSpace(s)
	if scheme, after, ok := strings.Cut(rest, "://"); ok {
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

// OpenLink returns a link that sends each query to the healthiest
// resolvers, every query from its own UDP socket, and accepts only the
// answers that match. Resolvers that stop answering are set aside and
// probed again later.
func (d *DNS) OpenLink(_ context.Context) (net.PacketConn, error) {
	return newPool(d.resolvers, d.fanout, d.timeout, d.log), nil
}

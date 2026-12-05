// SPDX-License-Identifier: AGPL-3.0-or-later

// Package carrier holds the bottom stages of a chain: the ones that put
// bytes on the real network.
package carrier

import (
	"context"
	"encoding/json"
	"fmt"
	"log/slog"
	"net"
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

type dnsOptions struct {
	Resolvers []string `json:"resolvers"`
	// Fanout sends every query to this many resolvers at once (default 1).
	// More costs bandwidth but rides out lossy or flaky resolvers.
	Fanout int `json:"fanout"`
	// TimeoutMS is how long a query waits for its answer (default 5000).
	TimeoutMS int `json:"timeout_ms"`
	// Fingerprint is the TLS client imitated towards tls:// and https://
	// resolvers: chrome (the default), firefox, safari, or go for Go's
	// own handshake.
	Fingerprint string `json:"fingerprint"`
}

// DNS is the DNS carrier stage.
type DNS struct {
	resolvers []Endpoint
	fanout    int
	timeout   time.Duration
	options   Options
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
	fingerprint, err := ParseFingerprint(opts.Fingerprint)
	if err != nil {
		return nil, fmt.Errorf("%w: %v", transport.ErrBadOptions, err)
	}
	d.options.Fingerprint = fingerprint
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

// NewDNS returns a DNS carrier for resolvers in any form ParseResolver
// reads. Duplicates are removed.
func NewDNS(resolvers []string) (*DNS, error) {
	if len(resolvers) == 0 {
		return nil, fmt.Errorf("%w: no resolvers", ErrBadResolver)
	}
	d := &DNS{fanout: 1, timeout: defaultQueryTimeout, log: slog.New(slog.DiscardHandler)}
	seen := make(map[Endpoint]bool)
	for _, r := range resolvers {
		e, err := ParseResolver(r)
		if err != nil {
			return nil, err
		}
		if !seen[e] {
			seen[e] = true
			d.resolvers = append(d.resolvers, e)
		}
	}
	return d, nil
}

func (d *DNS) Name() string                       { return DNSName }
func (d *DNS) Capabilities() transport.Capability { return transport.CapLink }
func (d *DNS) Close() error                       { return nil }

// OpenLink returns a link that sends each query to the healthiest
// resolvers and accepts only the answers that match. Resolvers that stop
// answering are set aside and probed again later.
func (d *DNS) OpenLink(_ context.Context) (net.PacketConn, error) {
	return newPool(d.resolvers, d.fanout, d.timeout, d.options, d.log), nil
}

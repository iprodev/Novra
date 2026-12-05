// SPDX-License-Identifier: AGPL-3.0-or-later

// Package scan finds recursive resolvers that can carry a Novra DNS tunnel
// to a given zone. Resolvers are probed over whatever transport their
// address names: UDP, TCP, TLS or HTTPS.
//
// Each resolver gets up to four probes, stopping at the first that fails:
//
//  1. reach: an A query for a random name in the zone must come back
//     NOERROR. Only the tunnel server answers that way, so this proves the
//     resolver reaches it.
//  2. long names: the same with a name of the full 253 characters, as the
//     tunnel uses; some resolvers refuse long names.
//  3. tunnel: a real tunnel poll must come back with a TXT answer, which
//     proves that responses of the tunnel's size and type get through.
//  4. hijacking: a name under .invalid cannot exist. Resolvers that answer it
//     with records anyway are reported, but not rejected for it.
package scan

import (
	"context"
	"crypto/rand"
	"encoding/base32"
	"errors"
	"fmt"
	"strings"
	"sync"
	"time"

	"golang.org/x/net/dns/dnsmessage"

	"github.com/iprodev/novra/internal/carrier"
	"github.com/iprodev/novra/internal/dnswire"
)

const (
	defaultTimeout     = 4 * time.Second
	defaultConcurrency = 64
	maxNameLen         = 253
)

// Options configure a scan.
type Options struct {
	Zone    dnswire.Zone
	Profile dnswire.Profile
	// Timeout bounds each probe. Zero means four seconds.
	Timeout time.Duration
	// Concurrency is how many resolvers are probed at once. Zero means 64.
	Concurrency int
	// Fingerprint is the TLS client imitated towards TLS and HTTPS
	// resolvers; it should be the one the tunnel will use.
	Fingerprint carrier.Fingerprint
}

// Result is what a scan learned about one resolver.
type Result struct {
	Resolver carrier.Endpoint
	// RTT is the round trip of the reach probe.
	RTT       time.Duration
	Reachable bool
	LongNames bool
	Tunnel    bool
	// Hijacks is true when the resolver answered a name that cannot exist
	// with records; that does not stop it from carrying the tunnel.
	Hijacks bool
	// Err explains the first probe that failed.
	Err error
}

// Usable reports whether the resolver can carry the tunnel.
func (r Result) Usable() bool { return r.Reachable && r.LongNames && r.Tunnel }

// Errors describing failed probes.
var (
	ErrUnreachable = errors.New("does not reach the tunnel server")
	ErrLongNames   = errors.New("refuses full-length names")
	ErrTunnel      = errors.New("does not return tunnel answers")
)

// Scan probes every resolver and calls report once per resolver, from a
// single goroutine, in completion order. It returns when all are done or
// ctx is cancelled.
func Scan(ctx context.Context, resolvers []carrier.Endpoint, opts Options, report func(Result)) {
	if opts.Timeout <= 0 {
		opts.Timeout = defaultTimeout
	}
	if opts.Concurrency <= 0 {
		opts.Concurrency = defaultConcurrency
	}

	jobs := make(chan carrier.Endpoint)
	results := make(chan Result)
	var wg sync.WaitGroup
	for i := 0; i < min(opts.Concurrency, len(resolvers)); i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for r := range jobs {
				res := probe(ctx, r, opts)
				select {
				case results <- res:
				case <-ctx.Done():
					return
				}
			}
		}()
	}
	go func() {
		defer close(jobs)
		for _, r := range resolvers {
			select {
			case jobs <- r:
			case <-ctx.Done():
				return
			}
		}
	}()
	go func() {
		wg.Wait()
		close(results)
	}()
	for res := range results {
		report(res)
	}
}

func probe(ctx context.Context, r carrier.Endpoint, opts Options) Result {
	res := Result{Resolver: r}
	client := carrier.NewClient(r, carrier.Options{Fingerprint: opts.Fingerprint})
	defer client.Close()
	exchange := func(query []byte) ([]byte, time.Duration, error) {
		pctx, cancel := context.WithTimeout(ctx, opts.Timeout)
		defer cancel()
		return client.Exchange(pctx, query)
	}

	// 1. Reach the tunnel server.
	q, err := addressQuery(randomLabel(8) + "." + opts.Zone.String() + ".")
	if err != nil {
		res.Err = err
		return res
	}
	resp, rtt, err := exchange(q)
	if err != nil || rcode(resp) != dnsmessage.RCodeSuccess {
		res.Err = fmt.Errorf("%w (%s)", ErrUnreachable, describe(resp, err))
		return res
	}
	res.Reachable, res.RTT = true, rtt

	// 2. Full-length names.
	q, err = addressQuery(longName(opts.Zone))
	if err != nil {
		res.Err = err
		return res
	}
	resp, _, err = exchange(q)
	if err != nil || rcode(resp) != dnsmessage.RCodeSuccess {
		res.Err = fmt.Errorf("%w (%s)", ErrLongNames, describe(resp, err))
		return res
	}
	res.LongNames = true

	// 3. A real tunnel poll.
	q, err = dnswire.ProbeQuery(opts.Zone, opts.Profile)
	if err != nil {
		res.Err = err
		return res
	}
	resp, _, err = exchange(q)
	if err == nil {
		err = dnswire.CheckTunnelResponse(resp, opts.Zone)
	}
	if err != nil {
		res.Err = fmt.Errorf("%w (%s)", ErrTunnel, describe(resp, err))
		return res
	}
	res.Tunnel = true

	// 4. Hijacking, for information.
	q, err = addressQuery(randomLabel(12) + ".invalid.")
	if err == nil {
		resp, _, err = exchange(q)
		res.Hijacks = err == nil && answers(resp) > 0
	}
	return res
}

// addressQuery builds an A query with EDNS(0).
func addressQuery(name string) ([]byte, error) {
	n, err := dnsmessage.NewName(name)
	if err != nil {
		return nil, err
	}
	var id [2]byte
	rand.Read(id[:])
	b := dnsmessage.NewBuilder(nil, dnsmessage.Header{ID: uint16(id[0])<<8 | uint16(id[1]), RecursionDesired: true})
	if err := b.StartQuestions(); err != nil {
		return nil, err
	}
	if err := b.Question(dnsmessage.Question{Name: n, Type: dnsmessage.TypeA, Class: dnsmessage.ClassINET}); err != nil {
		return nil, err
	}
	if err := b.StartAdditionals(); err != nil {
		return nil, err
	}
	var opt dnsmessage.ResourceHeader
	if err := opt.SetEDNS0(1232, dnsmessage.RCodeSuccess, false); err != nil {
		return nil, err
	}
	if err := b.OPTResource(opt, dnsmessage.OPTResource{}); err != nil {
		return nil, err
	}
	return b.Finish()
}

var labelEncoding = base32.StdEncoding.WithPadding(base32.NoPadding)

// randomLabel returns a random lowercase label of n characters.
func randomLabel(n int) string {
	b := make([]byte, n)
	rand.Read(b)
	return strings.ToLower(labelEncoding.EncodeToString(b))[:n]
}

// longName returns a random name in z of exactly maxNameLen characters
// (without the final dot), in labels of up to 63, like a full tunnel query.
func longName(z dnswire.Zone) string {
	room := maxNameLen - len(z.String())
	var b strings.Builder
	for room > 1 {
		n := min(63, room-1) // each label is followed by a dot
		b.WriteString(randomLabel(n))
		b.WriteByte('.')
		room -= n + 1
	}
	return b.String() + z.String() + "."
}

func rcode(resp []byte) dnsmessage.RCode {
	var p dnsmessage.Parser
	h, err := p.Start(resp)
	if err != nil {
		return dnsmessage.RCodeServerFailure
	}
	return h.RCode
}

func answers(resp []byte) int {
	var p dnsmessage.Parser
	if _, err := p.Start(resp); err != nil {
		return 0
	}
	p.SkipAllQuestions()
	all, _ := p.AllAnswers()
	return len(all)
}

func describe(resp []byte, err error) string {
	if err != nil {
		if errors.Is(err, carrier.ErrNoAnswer) || errors.Is(err, context.DeadlineExceeded) {
			return "no answer"
		}
		return err.Error()
	}
	return strings.TrimPrefix(rcode(resp).String(), "RCode")
}

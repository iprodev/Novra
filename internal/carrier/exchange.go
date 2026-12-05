// SPDX-License-Identifier: AGPL-3.0-or-later

package carrier

import (
	"bytes"
	"context"
	"crypto/x509"
	"errors"
	"fmt"
	"net"
	"net/netip"
	"strings"
	"time"

	"golang.org/x/net/dns/dnsmessage"
)

const (
	// udpBufferSize is the largest DNS message read from a UDP resolver.
	udpBufferSize = 4096
	// maxMessageSize is the largest DNS message there is.
	maxMessageSize = 65535
	// dialTimeout bounds connecting to a resolver, TLS handshake included.
	dialTimeout = 5 * time.Second
	// idleTimeout closes a connection to a resolver that nothing went
	// over for this long.
	idleTimeout = 30 * time.Second
)

// ErrNoAnswer is returned by Exchange when no matching response arrived
// in time.
var ErrNoAnswer = errors.New("carrier: no answer from resolver")

// Client exchanges DNS messages with one resolver. It is safe for
// concurrent use.
type Client interface {
	// Exchange sends query and waits, until ctx is done, for the response
	// that matches it. It returns the response, with the ID of the query,
	// and the round-trip time.
	Exchange(ctx context.Context, query []byte) ([]byte, time.Duration, error)
	// Close drops any connections to the resolver. Exchanges under way
	// fail.
	Close() error
}

// Options adjust how clients connect.
type Options struct {
	// Roots are the certificate authorities trusted for TLS and HTTPS
	// resolvers. Nil means the system's.
	Roots *x509.CertPool
	// Fingerprint is the TLS client imitated towards TLS and HTTPS
	// resolvers. Empty means Chrome.
	Fingerprint Fingerprint
}

// NewClient returns a client for one resolver. Nothing is sent until the
// first exchange.
func NewClient(e Endpoint, o Options) Client {
	switch e.Scheme {
	case SchemeTCP:
		return newStreamClient(func(ctx context.Context) (net.Conn, error) {
			var d net.Dialer
			return d.DialContext(ctx, "tcp", e.Addr.String())
		})
	case SchemeTLS:
		return newStreamClient(func(ctx context.Context) (net.Conn, error) {
			conn, _, err := o.dialTLS(ctx, e, []string{"dot"})
			return conn, err
		})
	case SchemeHTTPS:
		return newHTTPSClient(e, o)
	}
	return udpClient{addr: e.Addr}
}

// question identifies a query so that only its genuine response is taken.
type question struct {
	id   uint16
	name string // lowercase, as resolvers may change the case
	typ  dnsmessage.Type
}

func parseQuestion(msg []byte) (question, error) {
	var p dnsmessage.Parser
	h, err := p.Start(msg)
	if err != nil {
		return question{}, err
	}
	q, err := p.Question()
	if err != nil {
		return question{}, err
	}
	return question{id: h.ID, name: strings.ToLower(q.Name.String()), typ: q.Type}, nil
}

// matches reports whether resp answers q: same ID and same question.
// Anything else is treated as forged.
func (q question) matches(resp []byte) bool {
	got, err := parseQuestion(resp)
	if err != nil {
		return false
	}
	var p dnsmessage.Parser
	h, _ := p.Start(resp)
	return h.Response && got == q
}

// withID returns msg with its DNS message ID replaced.
func withID(msg []byte, id uint16) []byte {
	out := bytes.Clone(msg)
	out[0], out[1] = byte(id>>8), byte(id)
	return out
}

// contextError turns the end of ctx into the error Exchange reports: a
// deadline is a resolver that did not answer, a cancellation is the caller
// giving up.
func contextError(ctx context.Context) error {
	if errors.Is(ctx.Err(), context.DeadlineExceeded) {
		return ErrNoAnswer
	}
	return ctx.Err()
}

// udpClient sends every query from a socket of its own, so that an answer
// must match both the port and the ID of its query to be taken.
type udpClient struct {
	addr netip.AddrPort
}

func (c udpClient) Exchange(ctx context.Context, query []byte) ([]byte, time.Duration, error) {
	q, err := parseQuestion(query)
	if err != nil {
		return nil, 0, fmt.Errorf("carrier: query: %w", err)
	}
	conn, err := net.DialUDP("udp", nil, net.UDPAddrFromAddrPort(c.addr))
	if err != nil {
		return nil, 0, err
	}
	defer conn.Close()
	stop := context.AfterFunc(ctx, func() { conn.SetReadDeadline(time.Now()) })
	defer stop()

	start := time.Now()
	if _, err := conn.Write(query); err != nil {
		return nil, 0, err
	}
	buf := make([]byte, udpBufferSize)
	for {
		n, err := conn.Read(buf)
		if err != nil {
			if ctx.Err() != nil {
				return nil, 0, contextError(ctx)
			}
			return nil, 0, err
		}
		if q.matches(buf[:n]) {
			return bytes.Clone(buf[:n]), time.Since(start), nil
		}
	}
}

func (udpClient) Close() error { return nil }

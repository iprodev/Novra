// SPDX-License-Identifier: AGPL-3.0-or-later

package carrier

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"time"
)

// dnsMessageType is the media type of DNS messages (RFC 8484).
const dnsMessageType = "application/dns-message"

const (
	// pingAfter is how long an HTTP/2 connection may stay quiet before it
	// is checked with a ping, and pingTimeout how long the ping may take.
	pingAfter   = 10 * time.Second
	pingTimeout = 5 * time.Second
)

// errBadAnswer reports a response that does not answer the query sent.
var errBadAnswer = errors.New("carrier: resolver returned something else than the answer")

// httpsClient speaks DNS over HTTPS (RFC 8484): every query is a POST.
// HTTP/2 carries many queries on one connection.
type httpsClient struct {
	url       string
	transport *http.Transport
}

func newHTTPSClient(e Endpoint, o Options) *httpsClient {
	addr := e.Addr.String()
	return &httpsClient{
		url: e.url(),
		transport: &http.Transport{
			// Connect to the endpoint's address whatever the URL names;
			// nothing is looked up and no proxy is taken from the
			// environment.
			DialContext: func(ctx context.Context, _, _ string) (net.Conn, error) {
				var d net.Dialer
				return d.DialContext(ctx, "tcp", addr)
			},
			TLSClientConfig:     o.tlsConfig(e),
			ForceAttemptHTTP2:   true,
			TLSHandshakeTimeout: dialTimeout,
			IdleConnTimeout:     idleTimeout,
			MaxConnsPerHost:     streamConns,
			MaxIdleConnsPerHost: streamConns,
			DisableCompression:  true,
			// A connection that went quiet is checked with a ping and
			// dropped if that goes unanswered: after a change of
			// network, old connections die without anyone saying so.
			HTTP2: &http.HTTP2Config{SendPingTimeout: pingAfter, PingTimeout: pingTimeout},
		},
	}
}

func (c *httpsClient) Exchange(ctx context.Context, query []byte) ([]byte, time.Duration, error) {
	q, err := parseQuestion(query)
	if err != nil {
		return nil, 0, fmt.Errorf("carrier: query: %w", err)
	}
	// RFC 8484 section 4.1: an ID of zero lets HTTP caches work.
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.url, bytes.NewReader(withID(query, 0)))
	if err != nil {
		return nil, 0, err
	}
	req.Header.Set("Content-Type", dnsMessageType)
	req.Header.Set("Accept", dnsMessageType)
	req.Header.Set("User-Agent", "") // send none rather than Go's

	start := time.Now()
	resp, err := c.transport.RoundTrip(req)
	if err != nil {
		if ctx.Err() != nil {
			return nil, 0, contextError(ctx)
		}
		return nil, 0, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return nil, 0, fmt.Errorf("carrier: %s answered HTTP %d", c.url, resp.StatusCode)
	}
	msg, err := io.ReadAll(io.LimitReader(resp.Body, maxMessageSize+1))
	if err != nil {
		if ctx.Err() != nil {
			return nil, 0, contextError(ctx)
		}
		return nil, 0, err
	}
	if len(msg) < 2 || len(msg) > maxMessageSize {
		return nil, 0, errBadAnswer
	}
	msg[0], msg[1] = byte(q.id>>8), byte(q.id)
	if !q.matches(msg) {
		return nil, 0, errBadAnswer
	}
	return msg, time.Since(start), nil
}

func (c *httpsClient) Close() error {
	c.transport.CloseIdleConnections()
	return nil
}

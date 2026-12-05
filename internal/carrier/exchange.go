// SPDX-License-Identifier: AGPL-3.0-or-later

package carrier

import (
	"context"
	"errors"
	"fmt"
	"net"
	"net/netip"
	"strings"
	"time"

	"golang.org/x/net/dns/dnsmessage"
)

// maxMessageSize is the largest DNS message read from a resolver.
const maxMessageSize = 4096

// ErrNoAnswer is returned by Exchange when no matching response arrived.
var ErrNoAnswer = errors.New("carrier: no answer from resolver")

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
// Anything else arriving on the socket is treated as forged.
func (q question) matches(resp []byte) bool {
	got, err := parseQuestion(resp)
	if err != nil {
		return false
	}
	var p dnsmessage.Parser
	h, _ := p.Start(resp)
	return h.Response && got == q
}

// Exchange sends one query to a resolver from a fresh UDP socket and waits
// for the response that matches it, until ctx is done. It returns the
// response and the round-trip time.
func Exchange(ctx context.Context, resolver netip.AddrPort, query []byte) ([]byte, time.Duration, error) {
	q, err := parseQuestion(query)
	if err != nil {
		return nil, 0, fmt.Errorf("carrier: query: %w", err)
	}
	conn, err := net.DialUDP("udp", nil, net.UDPAddrFromAddrPort(resolver))
	if err != nil {
		return nil, 0, err
	}
	defer conn.Close()
	stop := context.AfterFunc(ctx, func() { conn.SetReadDeadline(time.Now()) })
	defer stop()
	return exchangeOn(conn, q, query, time.Time{})
}

// exchangeOn writes query on a connected socket and reads until the
// matching response, the deadline (if set), or an error.
func exchangeOn(conn *net.UDPConn, q question, query []byte, deadline time.Time) ([]byte, time.Duration, error) {
	if !deadline.IsZero() {
		conn.SetReadDeadline(deadline)
	}
	start := time.Now()
	if _, err := conn.Write(query); err != nil {
		return nil, 0, err
	}
	buf := make([]byte, maxMessageSize)
	for {
		n, err := conn.Read(buf)
		if err != nil {
			var ne net.Error
			if errors.As(err, &ne) && ne.Timeout() {
				return nil, 0, ErrNoAnswer
			}
			return nil, 0, err
		}
		if q.matches(buf[:n]) {
			return append([]byte(nil), buf[:n]...), time.Since(start), nil
		}
	}
}

// SPDX-License-Identifier: AGPL-3.0-or-later

package dnswire

import (
	"context"
	"errors"
	"log/slog"
	"net"
	"os"
	"strings"
	"sync"
	"time"

	"golang.org/x/net/dns/dnsmessage"

	"github.com/iprodev/novra/internal/deadline"
)

const (
	// defaultResponseDelay is how long a query may wait for downstream
	// data before it is answered empty. It stays under the ~2 s query
	// timeout of common public resolvers.
	defaultResponseDelay = time.Second
	// defaultIdleTimeout drops the queues of clients that stopped querying.
	defaultIdleTimeout = 2 * time.Minute
	// incomingQueueSize bounds upstream packets waiting for the session
	// layer, across all clients.
	incomingQueueSize = 1024
	// pendingQueueSize bounds queries waiting for an answer.
	pendingQueueSize = 256
)

// ServerConfig configures a Server.
type ServerConfig struct {
	Zone    Zone
	Profile Profile
	// ResponseDelay bounds how long a query waits for data. Zero means
	// one second.
	ResponseDelay time.Duration
	// IdleTimeout forgets clients that sent nothing for this long. Zero
	// means two minutes.
	IdleTimeout time.Duration
	Logger      *slog.Logger
}

// ClientAddr is the net.Addr of one tunnel client on the server side.
type ClientAddr ClientID

func (a ClientAddr) Network() string { return "dnswire" }
func (a ClientAddr) String() string  { return ClientID(a).String() }

// Server answers DNS queries for one zone and carries tunnel data in them.
// Sessions exposes the tunnelled datagrams of every client.
type Server struct {
	cfg      ServerConfig
	dns      net.PacketConn
	mtu      int
	sessions *sessionConn
	pending  chan pendingResponse
}

type pendingResponse struct {
	q    query
	from net.Addr
	id   ClientID
}

// NewServer prepares a server that will answer queries arriving on dns.
// The server owns dns from the moment Serve is called.
func NewServer(dns net.PacketConn, cfg ServerConfig) (*Server, error) {
	if cfg.Profile == nil || cfg.Zone.name == "" {
		return nil, errors.New("dnswire: server needs a zone and a profile")
	}
	if cfg.ResponseDelay <= 0 {
		cfg.ResponseDelay = defaultResponseDelay
	}
	if cfg.IdleTimeout <= 0 {
		cfg.IdleTimeout = defaultIdleTimeout
	}
	if cfg.Logger == nil {
		cfg.Logger = slog.New(slog.DiscardHandler)
	}
	mtu, err := downstreamMTU(cfg.Profile)
	if err != nil {
		return nil, err
	}
	return &Server{
		cfg:      cfg,
		dns:      dns,
		mtu:      mtu,
		sessions: newSessionConn(),
		pending:  make(chan pendingResponse, pendingQueueSize),
	}, nil
}

// Sessions is a net.PacketConn carrying the tunnelled datagrams of all
// clients. ReadFrom returns a ClientAddr; WriteTo takes one.
func (s *Server) Sessions() net.PacketConn { return s.sessions }

// MaxPacketSize is the largest downstream packet that fits in any response.
func (s *Server) MaxPacketSize() int { return s.mtu }

// Serve answers queries until ctx is cancelled or the DNS connection fails.
// It closes the DNS connection and Sessions before returning.
func (s *Server) Serve(ctx context.Context) error {
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	stop := context.AfterFunc(ctx, func() { s.dns.Close() })
	defer stop()

	var wg sync.WaitGroup
	wg.Add(2)
	go func() { defer wg.Done(); s.respondLoop(ctx) }()
	go func() { defer wg.Done(); s.expireLoop(ctx) }()

	err := s.receiveLoop(ctx)
	cancel()
	s.dns.Close()
	s.sessions.Close()
	wg.Wait()
	if ctx.Err() != nil && errors.Is(err, net.ErrClosed) {
		return nil
	}
	return err
}

func (s *Server) receiveLoop(ctx context.Context) error {
	buf := make([]byte, maxMessageSize)
	for {
		n, from, err := s.dns.ReadFrom(buf)
		if err != nil {
			if errors.Is(err, net.ErrClosed) || ctx.Err() != nil {
				return err
			}
			var ne net.Error
			if errors.As(err, &ne) && ne.Timeout() {
				continue
			}
			return err
		}
		s.handleQuery(buf[:n], from)
	}
}

// handleQuery answers anything that is not tunnel data at once, like an
// ordinary authoritative server would, and hands tunnel queries to the
// responder.
func (s *Server) handleQuery(msg []byte, from net.Addr) {
	q, err := parseQuery(msg)
	if err != nil {
		return // not worth answering
	}
	answer := func(rcode dnsmessage.RCode, aa bool) {
		if resp, err := buildResponse(q, rcode, aa, nil); err == nil {
			s.dns.WriteTo(resp, from)
		}
	}

	if q.header.OpCode != 0 {
		answer(dnsmessage.RCodeNotImplemented, false)
		return
	}
	if q.question.Name.Length == 0 || q.optCount > 1 {
		answer(dnsmessage.RCodeFormatError, false)
		return
	}
	prefix, inZone := splitName(q.question.Name.String(), s.cfg.Zone)
	if !inZone {
		answer(dnsmessage.RCodeRefused, false)
		return
	}
	if q.optCount == 1 && q.ednsVersion != 0 {
		answer(rcodeBadVers, true)
		return
	}
	// Names inside the zone exist; other types simply have no data.
	// Answering NODATA rather than NXDOMAIN keeps resolvers that minimise
	// query names (RFC 9156) walking down to the full name.
	if q.question.Type != dnsmessage.TypeTXT || prefix == "" {
		answer(dnsmessage.RCodeSuccess, true)
		return
	}
	payload, err := decodePrefix(prefix)
	if err != nil {
		answer(dnsmessage.RCodeNameError, true)
		return
	}
	id, packets, err := s.cfg.Profile.ParseUpstream(payload)
	if err != nil {
		answer(dnsmessage.RCodeNameError, true)
		return
	}
	if q.ednsSize < ednsPayloadSize {
		// Responses would not fit; the client must use EDNS(0).
		answer(dnsmessage.RCodeFormatError, true)
		return
	}

	s.sessions.touch(id)
	for _, p := range packets {
		s.sessions.deliver(p, ClientAddr(id))
	}

	select {
	case s.pending <- pendingResponse{q: q, from: from, id: id}:
	default:
		// Too many queries waiting: answer this one empty right away.
		if resp, err := buildResponse(q, dnsmessage.RCodeSuccess, true, []byte{}); err == nil {
			s.dns.WriteTo(resp, from)
		}
	}
}

// respondLoop answers tunnel queries, one at a time, filling each answer
// with as many downstream packets for that client as fit. A query waits up
// to ResponseDelay for its first packet, but a newer query cuts the wait
// short, so the server always keeps answering.
func (s *Server) respondLoop(ctx context.Context) {
	var next *pendingResponse
	for {
		rec := next
		next = nil
		if rec == nil {
			select {
			case r := <-s.pending:
				rec = &r
			case <-ctx.Done():
				return
			}
		}

		payload, newer := s.collect(ctx, *rec)
		next = newer
		resp, err := buildResponse(rec.q, dnsmessage.RCodeSuccess, true, payload)
		if err != nil {
			s.cfg.Logger.Debug("building response failed", "err", err)
			continue
		}
		if _, err := s.dns.WriteTo(resp, rec.from); err != nil && ctx.Err() == nil {
			s.cfg.Logger.Debug("sending response failed", "err", err)
		}
	}
}

// collect gathers downstream data for rec. It returns the payload and,
// if one arrived while waiting, the next query to answer.
func (s *Server) collect(ctx context.Context, rec pendingResponse) ([]byte, *pendingResponse) {
	room, err := responseRoom(rec.q)
	if err != nil {
		return []byte{}, nil
	}
	cq := s.sessions.queue(rec.id)
	payload := []byte{}
	timer := time.NewTimer(s.cfg.ResponseDelay)
	defer timer.Stop()

	for {
		p := cq.takeStash()
		if p == nil {
			select {
			case p = <-cq.out:
			default:
				if len(payload) > 0 {
					return payload, nil // only the first packet is waited for
				}
				select {
				case p = <-cq.out:
				case <-timer.C:
					return payload, nil
				case r := <-s.pending:
					return payload, &r
				case <-ctx.Done():
					return payload, nil
				}
			}
		}
		size := s.cfg.Profile.FrameSize(len(p))
		if len(payload)+size > room {
			if len(payload) == 0 {
				continue // can never fit; drop it
			}
			cq.stash = p
			return payload, nil
		}
		payload = s.cfg.Profile.AppendFrame(payload, p)
	}
}

func (s *Server) expireLoop(ctx context.Context) {
	t := time.NewTicker(s.cfg.IdleTimeout / 4)
	defer t.Stop()
	for {
		select {
		case <-t.C:
			s.sessions.expire(time.Now().Add(-s.cfg.IdleTimeout))
		case <-ctx.Done():
			return
		}
	}
}

// responseRoom is the TXT payload capacity of a response to q.
func responseRoom(q query) (int, error) {
	empty, err := buildResponse(q, dnsmessage.RCodeSuccess, true, []byte{})
	if err != nil {
		return 0, err
	}
	// The empty answer already holds one length byte.
	return txtCapacity(ednsPayloadSize - len(empty) + 1), nil
}

// downstreamMTU is the largest packet that fits in a response to a query
// with the longest possible name.
func downstreamMTU(p Profile) (int, error) {
	long := strings.Repeat("a", maxLabelLen)
	name, err := dnsmessage.NewName(long + "." + long + "." + long + "." + long[:61] + ".")
	if err != nil {
		return 0, err
	}
	room, err := responseRoom(query{
		question: dnsmessage.Question{Name: name, Type: dnsmessage.TypeTXT, Class: dnsmessage.ClassINET},
		optCount: 1,
		ednsSize: ednsPayloadSize,
	})
	if err != nil {
		return 0, err
	}
	return room - (p.FrameSize(room) - room), nil
}

// ---------------------------------------------------------------------------

// sessionConn is the server's net.PacketConn towards the session layer.
type sessionConn struct {
	in chan inbound

	mu      sync.Mutex
	clients map[ClientID]*clientQueue

	readDeadline *deadline.Deadline
	closed       chan struct{}
	closeOnce    sync.Once
}

type inbound struct {
	p    []byte
	from ClientAddr
}

// clientQueue holds downstream packets for one client. stash is only
// touched by the responder goroutine.
type clientQueue struct {
	out      chan []byte
	stash    []byte
	lastSeen time.Time
}

func (q *clientQueue) takeStash() []byte {
	p := q.stash
	q.stash = nil
	return p
}

func newSessionConn() *sessionConn {
	return &sessionConn{
		in:           make(chan inbound, incomingQueueSize),
		clients:      make(map[ClientID]*clientQueue),
		readDeadline: deadline.New(),
		closed:       make(chan struct{}),
	}
}

func (c *sessionConn) queue(id ClientID) *clientQueue {
	c.mu.Lock()
	defer c.mu.Unlock()
	q, ok := c.clients[id]
	if !ok {
		q = &clientQueue{out: make(chan []byte, queueSize), lastSeen: time.Now()}
		c.clients[id] = q
	}
	return q
}

func (c *sessionConn) touch(id ClientID) {
	q := c.queue(id)
	c.mu.Lock()
	q.lastSeen = time.Now()
	c.mu.Unlock()
}

func (c *sessionConn) expire(before time.Time) {
	c.mu.Lock()
	defer c.mu.Unlock()
	for id, q := range c.clients {
		if q.lastSeen.Before(before) {
			delete(c.clients, id)
		}
	}
}

func (c *sessionConn) deliver(p []byte, from ClientAddr) {
	select {
	case c.in <- inbound{p: append([]byte(nil), p...), from: from}:
	default:
	}
}

func (c *sessionConn) ReadFrom(p []byte) (int, net.Addr, error) {
	select {
	case m := <-c.in:
		return copy(p, m.p), m.from, nil
	case <-c.closed:
		return 0, nil, net.ErrClosed
	case <-c.readDeadline.Done():
		return 0, nil, os.ErrDeadlineExceeded
	}
}

func (c *sessionConn) WriteTo(p []byte, addr net.Addr) (int, error) {
	to, ok := addr.(ClientAddr)
	if !ok {
		return 0, errors.New("dnswire: address is not a ClientAddr")
	}
	select {
	case <-c.closed:
		return 0, net.ErrClosed
	default:
	}
	select {
	case c.queue(ClientID(to)).out <- append([]byte(nil), p...):
	default:
	}
	return len(p), nil
}

func (c *sessionConn) Close() error {
	c.closeOnce.Do(func() { close(c.closed) })
	return nil
}

func (c *sessionConn) LocalAddr() net.Addr { return ClientAddr{} }

func (c *sessionConn) SetDeadline(t time.Time) error {
	c.readDeadline.Set(t)
	return nil
}

func (c *sessionConn) SetReadDeadline(t time.Time) error {
	c.readDeadline.Set(t)
	return nil
}

func (c *sessionConn) SetWriteDeadline(time.Time) error { return nil }

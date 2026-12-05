// SPDX-License-Identifier: AGPL-3.0-or-later

package carrier

import (
	"log/slog"
	"math/rand/v2"
	"net"
	"net/netip"
	"os"
	"sync"
	"time"

	"github.com/iprodev/novra/internal/deadline"
	"github.com/iprodev/novra/internal/transport"
)

const (
	// defaultQueryTimeout covers the server's one-second hold on a query
	// plus a slow resolver on each side of it.
	defaultQueryTimeout = 5 * time.Second
	// maxInFlight bounds outstanding queries across all resolvers; beyond
	// it, queries are dropped like packets on a full link.
	maxInFlight = 256
	// responseQueue bounds responses waiting for the reader.
	responseQueue = 256

	// A resolver is set aside after deadAfter timeouts in a row, for
	// minBackoff at first and up to maxBackoff, doubling each time it
	// fails a probe. When the time is up it gets one probe query.
	deadAfter  = 4
	minBackoff = 10 * time.Second
	maxBackoff = 2 * time.Minute

	// priorRTT stands in for a resolver that has not answered yet.
	priorRTT = 500 * time.Millisecond
)

// resolver is one resolver and what the pool knows about it.
type resolver struct {
	addr netip.AddrPort

	mu        sync.Mutex
	srtt      time.Duration // smoothed RTT; 0 until the first answer
	loss      float64       // smoothed share of queries without answer
	failures  int           // consecutive timeouts
	deadUntil time.Time
	backoff   time.Duration
	sent      uint64
	answered  uint64
}

// score is lower for better resolvers: round trip, inflated by loss.
func (r *resolver) score() float64 {
	rtt := r.srtt
	if rtt == 0 {
		rtt = priorRTT
	}
	return rtt.Seconds() * (1 + 4*r.loss)
}

func (r *resolver) usable(now time.Time) bool {
	return r.failures < deadAfter || !now.Before(r.deadUntil)
}

// success records an answer. It returns true if the resolver was dead.
func (r *resolver) success(rtt time.Duration) (revived bool) {
	r.mu.Lock()
	defer r.mu.Unlock()
	revived = r.failures >= deadAfter
	if r.srtt == 0 {
		r.srtt = rtt
	} else {
		r.srtt += (rtt - r.srtt) / 8
	}
	r.loss *= 0.9
	r.failures = 0
	r.backoff = 0
	r.answered++
	return revived
}

// failure records a timeout. It returns true when the resolver has just
// been set aside.
func (r *resolver) failure(now time.Time, minBackoff, maxBackoff time.Duration) (died bool) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.loss = r.loss*0.9 + 0.1
	r.failures++
	if r.failures < deadAfter {
		return false
	}
	if r.backoff == 0 {
		r.backoff = minBackoff
	} else {
		r.backoff = min(r.backoff*2, maxBackoff)
	}
	r.deadUntil = now.Add(r.backoff)
	return r.failures == deadAfter
}

// ResolverStats is a snapshot of one resolver's health.
type ResolverStats struct {
	Addr     netip.AddrPort
	RTT      time.Duration
	Loss     float64
	Alive    bool
	Sent     uint64
	Answered uint64
}

// pool is the link returned by DNS.OpenLink: every written message is a
// query sent to the best resolvers, each from its own UDP socket; matching
// answers are returned by ReadFrom in arrival order.
type pool struct {
	resolvers  []*resolver
	fanout     int
	timeout    time.Duration
	minBackoff time.Duration
	maxBackoff time.Duration
	log        *slog.Logger

	responses chan []byte
	slots     chan struct{}

	mu     sync.Mutex
	conns  map[*net.UDPConn]struct{}
	closed bool

	done         chan struct{}
	closeOnce    sync.Once
	wg           sync.WaitGroup
	readDeadline *deadline.Deadline
}

func newPool(addrs []netip.AddrPort, fanout int, timeout time.Duration, log *slog.Logger) *pool {
	p := &pool{
		fanout:       min(max(fanout, 1), len(addrs)),
		timeout:      timeout,
		minBackoff:   minBackoff,
		maxBackoff:   maxBackoff,
		log:          log,
		responses:    make(chan []byte, responseQueue),
		slots:        make(chan struct{}, maxInFlight),
		conns:        make(map[*net.UDPConn]struct{}),
		done:         make(chan struct{}),
		readDeadline: deadline.New(),
	}
	for _, a := range addrs {
		p.resolvers = append(p.resolvers, &resolver{addr: a})
	}
	return p
}

// pick chooses n distinct resolvers. Among usable ones it repeatedly takes
// the better of two at random ("power of two choices"), which favours good
// resolvers without sending everything to one. When none is usable, the one
// whose back-off ends first is probed.
func (p *pool) pick(n int, now time.Time) []*resolver {
	var cands []*resolver
	for _, r := range p.resolvers {
		r.mu.Lock()
		ok := r.usable(now)
		r.mu.Unlock()
		if ok {
			cands = append(cands, r)
		}
	}
	if len(cands) == 0 {
		var soonest *resolver
		var at time.Time
		for _, r := range p.resolvers {
			r.mu.Lock()
			until := r.deadUntil
			r.mu.Unlock()
			if soonest == nil || until.Before(at) {
				soonest, at = r, until
			}
		}
		return []*resolver{soonest}
	}

	picked := make([]*resolver, 0, n)
	for len(picked) < n && len(cands) > 0 {
		i := rand.IntN(len(cands))
		if len(cands) > 1 {
			j := rand.IntN(len(cands) - 1)
			if j >= i {
				j++
			}
			cands[i].mu.Lock()
			si := cands[i].score()
			cands[i].mu.Unlock()
			cands[j].mu.Lock()
			sj := cands[j].score()
			cands[j].mu.Unlock()
			if sj < si {
				i = j
			}
		}
		picked = append(picked, cands[i])
		cands = append(cands[:i], cands[i+1:]...)
	}
	return picked
}

// WriteTo sends p as a query to the chosen resolvers. It never blocks.
func (p *pool) WriteTo(msg []byte, _ net.Addr) (int, error) {
	select {
	case <-p.done:
		return 0, net.ErrClosed
	default:
	}
	q, err := parseQuestion(msg)
	if err != nil {
		return 0, err
	}
	query := append([]byte(nil), msg...)
	for _, r := range p.pick(p.fanout, time.Now()) {
		select {
		case p.slots <- struct{}{}:
		default:
			return len(msg), nil // too many queries in flight: drop
		}
		if !p.start(func() { p.query(r, q, query) }) {
			<-p.slots
			return 0, net.ErrClosed
		}
	}
	return len(msg), nil
}

// start runs f in a goroutine unless the pool is closed. Registering under
// the lock orders every wg.Add before the wg.Wait in Close.
func (p *pool) start(f func()) bool {
	p.mu.Lock()
	defer p.mu.Unlock()
	if p.closed {
		return false
	}
	p.wg.Add(1)
	go func() {
		defer p.wg.Done()
		defer func() { <-p.slots }()
		f()
	}()
	return true
}

func (p *pool) query(r *resolver, q question, msg []byte) {
	conn, err := net.DialUDP("udp", nil, net.UDPAddrFromAddrPort(r.addr))
	if err != nil {
		return
	}
	if !p.track(conn) {
		conn.Close()
		return
	}
	defer p.untrack(conn)

	r.mu.Lock()
	r.sent++
	r.mu.Unlock()

	resp, rtt, err := exchangeOn(conn, q, msg, time.Now().Add(p.timeout))
	if err != nil {
		select {
		case <-p.done:
			return // closed under us; not the resolver's fault
		default:
		}
		if err == ErrNoAnswer && r.failure(time.Now(), p.minBackoff, p.maxBackoff) {
			p.log.Info("resolver not answering; setting it aside", "resolver", r.addr)
		}
		return
	}
	if r.success(rtt) {
		p.log.Info("resolver answering again", "resolver", r.addr)
	}
	select {
	case p.responses <- resp:
	default:
	}
}

func (p *pool) track(c *net.UDPConn) bool {
	p.mu.Lock()
	defer p.mu.Unlock()
	if p.closed {
		return false
	}
	p.conns[c] = struct{}{}
	return true
}

func (p *pool) untrack(c *net.UDPConn) {
	p.mu.Lock()
	delete(p.conns, c)
	p.mu.Unlock()
	c.Close()
}

// ReadFrom returns the next answer.
func (p *pool) ReadFrom(b []byte) (int, net.Addr, error) {
	select {
	case resp := <-p.responses:
		return copy(b, resp), transport.PeerAddr{}, nil
	case <-p.done:
		return 0, nil, net.ErrClosed
	case <-p.readDeadline.Done():
		return 0, nil, os.ErrDeadlineExceeded
	}
}

// Close stops all queries in flight.
func (p *pool) Close() error {
	p.closeOnce.Do(func() {
		close(p.done)
		p.mu.Lock()
		p.closed = true
		for c := range p.conns {
			c.Close()
		}
		p.mu.Unlock()
		p.wg.Wait()
	})
	return nil
}

// Stats reports the health of every resolver.
func (p *pool) Stats() []ResolverStats {
	now := time.Now()
	out := make([]ResolverStats, 0, len(p.resolvers))
	for _, r := range p.resolvers {
		r.mu.Lock()
		out = append(out, ResolverStats{
			Addr: r.addr, RTT: r.srtt, Loss: r.loss, Alive: r.usable(now),
			Sent: r.sent, Answered: r.answered,
		})
		r.mu.Unlock()
	}
	return out
}

func (p *pool) LocalAddr() net.Addr { return transport.PeerAddr{} }

func (p *pool) SetDeadline(t time.Time) error {
	p.readDeadline.Set(t)
	return nil
}

func (p *pool) SetReadDeadline(t time.Time) error {
	p.readDeadline.Set(t)
	return nil
}

func (p *pool) SetWriteDeadline(time.Time) error { return nil }

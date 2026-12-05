// SPDX-License-Identifier: AGPL-3.0-or-later

// Package e2e runs a Novra client and server against each other over a
// lossy, delayed network made of real loopback sockets.
package e2e

import (
	"bytes"
	"context"
	"crypto/sha256"
	"io"
	"math/rand/v2"
	"net"
	"net/http"
	"net/http/httptest"
	"sync"
	"testing"
	"time"

	"github.com/iprodev/novra/internal/builtin"
	"github.com/iprodev/novra/internal/chain"
	"github.com/iprodev/novra/internal/config"
	"github.com/iprodev/novra/internal/noise"
	"github.com/iprodev/novra/internal/relay"
	"github.com/iprodev/novra/internal/server"
	"github.com/iprodev/novra/internal/socks5"
	"github.com/iprodev/novra/internal/transport"
)

const zone = "t.example.com"

// impairedPath forwards UDP between one client and target, dropping and
// delaying datagrams in both directions, like a congested resolver path.
type impairedPath struct {
	conn   *net.UDPConn
	target *net.UDPAddr
	loss   float64
	delay  time.Duration

	mu     sync.Mutex
	client net.Addr
	rng    *rand.Rand
}

func newImpairedPath(t *testing.T, target *net.UDPAddr, loss float64, delay time.Duration) *net.UDPAddr {
	t.Helper()
	front, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	back, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	p := &impairedPath{conn: front, target: target, loss: loss, delay: delay, rng: rand.New(rand.NewPCG(1, 2))}
	go p.pump(front, func(from net.Addr) (*net.UDPConn, net.Addr) {
		p.mu.Lock()
		p.client = from
		p.mu.Unlock()
		return back, target
	})
	go p.pump(back, func(net.Addr) (*net.UDPConn, net.Addr) {
		p.mu.Lock()
		defer p.mu.Unlock()
		return front, p.client
	})
	t.Cleanup(func() { front.Close(); back.Close() })
	return front.LocalAddr().(*net.UDPAddr)
}

func (p *impairedPath) pump(in *net.UDPConn, route func(net.Addr) (*net.UDPConn, net.Addr)) {
	buf := make([]byte, 4096)
	for {
		n, from, err := in.ReadFrom(buf)
		if err != nil {
			return
		}
		out, to := route(from)
		p.mu.Lock()
		drop := p.rng.Float64() < p.loss
		p.mu.Unlock()
		if drop || to == nil {
			continue
		}
		msg := append([]byte(nil), buf[:n]...)
		time.AfterFunc(p.delay, func() { out.WriteTo(msg, to) })
	}
}

// directDialer dials TCP straight from the server host.
type directDialer struct{}

func (directDialer) DialStream(ctx context.Context, dst transport.Address) (net.Conn, error) {
	var d net.Dialer
	return d.DialContext(ctx, "tcp", dst.String())
}

func TestEndToEnd(t *testing.T) {
	body := make([]byte, 256<<10)
	rand.NewChaCha8([32]byte{3, 4}).Read(body)
	origin := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.Write(body)
	}))
	defer origin.Close()

	cases := []struct {
		name     string
		protocol string
		mode     string
		exit     string
	}{
		// Novra's own format, the server relays.
		{"native relay", "novra", server.ModeRelay, "relay"},
		// dnstt-style deployment: the server pipes every stream to a
		// SOCKS5 proxy, and the client speaks SOCKS5 through the tunnel.
		{"dnstt pipe to socks5", "dnstt", server.ModePipe, "socks5"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			ctx, cancel := context.WithTimeout(context.Background(), 90*time.Second)
			defer cancel()

			upstream := ""
			if tc.mode == server.ModePipe {
				upstream = startSOCKS5(t, ctx)
			}
			serverAddr, pub := startServer(t, ctx, tc.protocol, tc.mode, upstream)
			resolver := newImpairedPath(t, serverAddr, 0.05, 30*time.Millisecond)

			// Go through a share link, as a real client would.
			p, err := server.ClientProfile(server.LinkOptions{
				Zone: zone, PublicKey: pub, Protocol: tc.protocol, Exit: tc.exit,
				Resolvers: []string{resolver.String()},
			})
			if err != nil {
				t.Fatal(err)
			}
			link, err := config.EncodeLink(p)
			if err != nil {
				t.Fatal(err)
			}
			p, err = config.DecodeLink(link)
			if err != nil {
				t.Fatal(err)
			}

			ch, err := chain.Build(ctx, builtin.Registry(), transport.Env{}, p.Chains[0])
			if err != nil {
				t.Fatalf("Build: %v", err)
			}
			defer ch.Close()
			dialer, _ := ch.Dialer()
			proxy := startSOCKS5WithDialer(t, ctx, dialer)

			start := time.Now()
			got := fetchThroughSOCKS5(t, ctx, proxy, origin.URL)
			if sha256.Sum256(got) != sha256.Sum256(body) {
				t.Fatalf("body differs: got %d bytes, want %d", len(got), len(body))
			}
			t.Logf("%d KiB in %v over 5%% loss and 30 ms delay", len(got)>>10, time.Since(start).Round(time.Millisecond))
		})
	}
}

func startServer(t *testing.T, ctx context.Context, protocol, mode, upstream string) (*net.UDPAddr, []byte) {
	t.Helper()
	priv, pub, err := noise.GenerateKey()
	if err != nil {
		t.Fatal(err)
	}
	conn, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	sctx, cancel := context.WithCancel(ctx)
	done := make(chan error, 1)
	go func() {
		done <- server.Serve(sctx, server.Config{
			Zone: zone, PrivateKey: priv, Protocol: protocol, Mode: mode, Upstream: upstream,
			Policy: relay.Policy{AllowPrivate: true}, // the test origin is on loopback
		}, conn)
	}()
	t.Cleanup(func() {
		cancel()
		if err := <-done; err != nil {
			t.Errorf("server: %v", err)
		}
	})
	return conn.LocalAddr().(*net.UDPAddr), pub
}

func startSOCKS5(t *testing.T, ctx context.Context) string {
	return startSOCKS5WithDialer(t, ctx, directDialer{})
}

func startSOCKS5WithDialer(t *testing.T, ctx context.Context, d transport.StreamDialer) string {
	t.Helper()
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	sctx, cancel := context.WithCancel(ctx)
	done := make(chan struct{})
	go func() { (&socks5.Server{Dialer: d}).Serve(sctx, ln); close(done) }()
	t.Cleanup(func() { cancel(); <-done })
	return ln.Addr().String()
}

func fetchThroughSOCKS5(t *testing.T, ctx context.Context, proxy, url string) []byte {
	t.Helper()
	client := &http.Client{Transport: &http.Transport{
		DialContext: func(ctx context.Context, _, addr string) (net.Conn, error) {
			dst, err := transport.ParseAddress(addr)
			if err != nil {
				return nil, err
			}
			var d net.Dialer
			conn, err := d.DialContext(ctx, "tcp", proxy)
			if err != nil {
				return nil, err
			}
			if err := socks5.Connect(conn, dst); err != nil {
				conn.Close()
				return nil, err
			}
			return conn, nil
		},
	}}
	req, _ := http.NewRequestWithContext(ctx, http.MethodGet, url, nil)
	resp, err := client.Do(req)
	if err != nil {
		t.Fatalf("GET through the tunnel: %v", err)
	}
	defer resp.Body.Close()
	var buf bytes.Buffer
	if _, err := io.Copy(&buf, resp.Body); err != nil {
		t.Fatalf("reading body after %d bytes: %v", buf.Len(), err)
	}
	return buf.Bytes()
}

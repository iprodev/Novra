// SPDX-License-Identifier: AGPL-3.0-or-later

package scan

import (
	"context"
	"errors"
	"net"
	"net/netip"
	"strings"
	"testing"
	"time"

	"golang.org/x/net/dns/dnsmessage"

	"github.com/iprodev/novra/internal/carrier"
	"github.com/iprodev/novra/internal/dnswire"
)

// startTunnelServer runs only the DNS side of a tunnel server.
func startTunnelServer(t *testing.T, zone dnswire.Zone) netip.AddrPort {
	t.Helper()
	conn, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	srv, err := dnswire.NewServer(conn, dnswire.ServerConfig{Zone: zone, Profile: dnswire.Native, ResponseDelay: 50 * time.Millisecond})
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() { srv.Serve(ctx); close(done) }()
	t.Cleanup(func() { cancel(); <-done })
	return conn.LocalAddr().(*net.UDPAddr).AddrPort()
}

// fakeResolver answers each query with handle's result, or not at all
// when it returns nil.
func fakeResolver(t *testing.T, handle func([]byte) []byte) netip.AddrPort {
	t.Helper()
	c, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	go func() {
		buf := make([]byte, 4096)
		for {
			n, from, err := c.ReadFrom(buf)
			if err != nil {
				return
			}
			q := append([]byte(nil), buf[:n]...)
			go func() {
				if resp := handle(q); resp != nil {
					c.WriteTo(resp, from)
				}
			}()
		}
	}()
	t.Cleanup(func() { c.Close() })
	return c.LocalAddr().(*net.UDPAddr).AddrPort()
}

// forwarder behaves like a recursive resolver: names in the zone go to the
// tunnel server, every other name does not exist.
func forwarder(to netip.AddrPort) func([]byte) []byte {
	return func(q []byte) []byte {
		if !strings.HasSuffix(strings.ToLower(queryName(q)), ".t.example.com.") {
			return reply(q, dnsmessage.RCodeNameError, netip.Addr{})
		}
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		defer cancel()
		resp, _, err := carrier.Exchange(ctx, to, q)
		if err != nil {
			return nil
		}
		return resp
	}
}

// reply answers q with rcode and, if a is valid, one A record.
func reply(q []byte, rcode dnsmessage.RCode, a netip.Addr) []byte {
	var p dnsmessage.Parser
	h, err := p.Start(q)
	if err != nil {
		return nil
	}
	question, err := p.Question()
	if err != nil {
		return nil
	}
	b := dnsmessage.NewBuilder(nil, dnsmessage.Header{ID: h.ID, Response: true, RCode: rcode})
	b.StartQuestions()
	b.Question(question)
	if a.IsValid() {
		b.StartAnswers()
		b.AResource(dnsmessage.ResourceHeader{Name: question.Name, Class: dnsmessage.ClassINET, TTL: 60}, dnsmessage.AResource{A: a.As4()})
	}
	msg, _ := b.Finish()
	return msg
}

func queryName(q []byte) string {
	var p dnsmessage.Parser
	p.Start(q)
	question, _ := p.Question()
	return question.Name.String()
}

func TestScan(t *testing.T) {
	zone, _ := dnswire.ParseZone("t.example.com")
	server := startTunnelServer(t, zone)

	good := fakeResolver(t, forwarder(server))
	shortOnly := fakeResolver(t, func(q []byte) []byte {
		if len(queryName(q)) > 120 {
			return reply(q, dnsmessage.RCodeFormatError, netip.Addr{})
		}
		return forwarder(server)(q)
	})
	hijacker := fakeResolver(t, func(q []byte) []byte {
		return reply(q, dnsmessage.RCodeSuccess, netip.MustParseAddr("10.10.34.34"))
	})
	// Carries the tunnel, but answers names that do not exist.
	adInjector := fakeResolver(t, func(q []byte) []byte {
		if strings.HasSuffix(queryName(q), ".invalid.") {
			return reply(q, dnsmessage.RCodeSuccess, netip.MustParseAddr("10.10.34.35"))
		}
		return forwarder(server)(q)
	})
	silent := fakeResolver(t, func([]byte) []byte { return nil })
	elsewhere := fakeResolver(t, func(q []byte) []byte { return reply(q, dnsmessage.RCodeNameError, netip.Addr{}) })

	got := map[netip.AddrPort]Result{}
	Scan(context.Background(), []netip.AddrPort{good, shortOnly, hijacker, adInjector, silent, elsewhere},
		Options{Zone: zone, Profile: dnswire.Native, Timeout: 500 * time.Millisecond},
		func(r Result) { got[r.Resolver] = r })

	if len(got) != 6 {
		t.Fatalf("got %d results", len(got))
	}
	if r := got[good]; !r.Usable() || r.Hijacks || r.RTT <= 0 || r.Err != nil {
		t.Errorf("good resolver: %+v", r)
	}
	if r := got[shortOnly]; r.Usable() || !r.Reachable || !errors.Is(r.Err, ErrLongNames) {
		t.Errorf("short-name resolver: %+v", r)
	}
	if r := got[hijacker]; r.Usable() || !errors.Is(r.Err, ErrTunnel) || !r.Reachable {
		t.Errorf("hijacking resolver: %+v", r)
	}
	if r := got[adInjector]; !r.Usable() || !r.Hijacks {
		t.Errorf("ad-injecting resolver: %+v", r)
	}
	if r := got[silent]; r.Usable() || !errors.Is(r.Err, ErrUnreachable) || !strings.Contains(r.Err.Error(), "no answer") {
		t.Errorf("silent resolver: %+v", r)
	}
	if r := got[elsewhere]; r.Reachable || !strings.Contains(r.Err.Error(), "NameError") {
		t.Errorf("resolver that cannot reach the zone: %+v", r)
	}
}

func TestLongNameIsFullLength(t *testing.T) {
	for _, z := range []string{"t.example.com", "a.b", "tunnel.some-long-domain-name.example.org"} {
		zone, _ := dnswire.ParseZone(z)
		name := longName(zone)
		if l := len(strings.TrimSuffix(name, ".")); l < maxNameLen-1 || l > maxNameLen {
			t.Errorf("%s: long name has %d characters", z, l)
		}
		if _, err := dnsmessage.NewName(name); err != nil {
			t.Errorf("%s: %v", z, err)
		}
	}
}

func TestParseTargets(t *testing.T) {
	in := `
# Iranian resolvers
1.1.1.1, 8.8.8.8:5353
udp://9.9.9.9:53   1.1.1.1
10.0.0.0/30
2001:db8::/126
`
	got, err := ParseTargets(strings.NewReader(in), 100)
	if err != nil {
		t.Fatal(err)
	}
	var s []string
	for _, a := range got {
		s = append(s, a.String())
	}
	want := "1.1.1.1:53 8.8.8.8:5353 9.9.9.9:53 10.0.0.1:53 10.0.0.2:53 " +
		"[2001:db8::]:53 [2001:db8::1]:53 [2001:db8::2]:53 [2001:db8::3]:53"
	if strings.Join(s, " ") != want {
		t.Errorf("got  %s\nwant %s", strings.Join(s, " "), want)
	}

	for _, bad := range []string{"not-an-ip", "1.2.3.0/33", "doh://x/q"} {
		if _, err := ParseTargets(strings.NewReader(bad), 100); err == nil {
			t.Errorf("accepted %q", bad)
		}
	}
	if _, err := ParseTargets(strings.NewReader("10.0.0.0/16"), 1000); !errors.Is(err, ErrTooMany) {
		t.Errorf("a /16 within a limit of 1000: %v", err)
	}
	if got, err := ParseTargets(strings.NewReader("10.0.0.0/22"), 1024); err != nil || len(got) != 1022 {
		t.Errorf("/22: %d addresses, %v", len(got), err)
	}
}

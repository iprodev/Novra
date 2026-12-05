// SPDX-License-Identifier: AGPL-3.0-or-later

package dnswire

import (
	"bytes"
	"context"
	"fmt"
	"net"
	"sync"
	"testing"
	"time"

	"golang.org/x/net/dns/dnsmessage"

	"github.com/iprodev/novra/internal/transport"
)

// udpLink is a link to one fixed UDP address, like the DNS carrier.
type udpLink struct {
	*net.UDPConn
	to *net.UDPAddr
}

func (l udpLink) WriteTo(p []byte, _ net.Addr) (int, error) { return l.UDPConn.WriteTo(p, l.to) }

func startServer(t *testing.T, p Profile) (*Server, *net.UDPAddr) {
	t.Helper()
	conn, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	srv, err := NewServer(conn, ServerConfig{
		Zone:          mustZone(t, "t.example.com"),
		Profile:       p,
		ResponseDelay: 200 * time.Millisecond,
	})
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan error, 1)
	go func() { done <- srv.Serve(ctx) }()
	t.Cleanup(func() {
		cancel()
		if err := <-done; err != nil {
			t.Errorf("Serve: %v", err)
		}
	})
	return srv, conn.LocalAddr().(*net.UDPAddr)
}

func dialLink(t *testing.T, to *net.UDPAddr) udpLink {
	t.Helper()
	c, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	return udpLink{c, to}
}

// exchange sends one raw query and returns the parsed response header and
// answer count.
func exchange(t *testing.T, to *net.UDPAddr, q []byte) (dnsmessage.Header, int) {
	t.Helper()
	link := dialLink(t, to)
	defer link.Close()
	if _, err := link.WriteTo(q, nil); err != nil {
		t.Fatal(err)
	}
	link.SetReadDeadline(time.Now().Add(3 * time.Second))
	buf := make([]byte, 4096)
	n, _, err := link.ReadFrom(buf)
	if err != nil {
		t.Fatalf("no response: %v", err)
	}
	var p dnsmessage.Parser
	h, err := p.Start(buf[:n])
	if err != nil {
		t.Fatal(err)
	}
	p.SkipAllQuestions()
	answers, _ := p.AllAnswers()
	return h, len(answers)
}

func rawQuery(t *testing.T, name string, typ dnsmessage.Type, edns int) []byte {
	t.Helper()
	b := dnsmessage.NewBuilder(nil, dnsmessage.Header{ID: 7, RecursionDesired: true})
	b.StartQuestions()
	b.Question(dnsmessage.Question{Name: dnsmessage.MustNewName(name), Type: typ, Class: dnsmessage.ClassINET})
	if edns > 0 {
		b.StartAdditionals()
		var opt dnsmessage.ResourceHeader
		opt.SetEDNS0(edns, dnsmessage.RCodeSuccess, false)
		b.OPTResource(opt, dnsmessage.OPTResource{})
	}
	msg, err := b.Finish()
	if err != nil {
		t.Fatal(err)
	}
	return msg
}

func TestServerAnswersLikeAnAuthoritativeServer(t *testing.T) {
	_, addr := startServer(t, Native)
	tunnel, _ := encodeName(Native.AppendUpstream(nil, NewClientID(), nil), mustZone(t, "t.example.com"))

	tests := []struct {
		name    string
		query   []byte
		rcode   dnsmessage.RCode
		aa      bool
		answers int
	}{
		{"outside the zone", rawQuery(t, "example.org.", dnsmessage.TypeA, 1232), dnsmessage.RCodeRefused, false, 0},
		{"zone apex", rawQuery(t, "t.example.com.", dnsmessage.TypeSOA, 1232), dnsmessage.RCodeSuccess, true, 0},
		{"other type inside", rawQuery(t, "x.t.example.com.", dnsmessage.TypeA, 1232), dnsmessage.RCodeSuccess, true, 0},
		{"not base32", rawQuery(t, "not-base32!.t.example.com.", dnsmessage.TypeTXT, 1232), dnsmessage.RCodeNameError, true, 0},
		{"not tunnel data", rawQuery(t, "aaaa.t.example.com.", dnsmessage.TypeTXT, 1232), dnsmessage.RCodeNameError, true, 0},
		{"no EDNS", rawQuery(t, tunnel.String(), dnsmessage.TypeTXT, 0), dnsmessage.RCodeFormatError, true, 0},
		{"tunnel poll", rawQuery(t, tunnel.String(), dnsmessage.TypeTXT, 1232), dnsmessage.RCodeSuccess, true, 1},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			h, answers := exchange(t, addr, tt.query)
			if h.RCode != tt.rcode || h.Authoritative != tt.aa || answers != tt.answers || h.ID != 7 {
				t.Errorf("got rcode %v aa %v answers %d id %d; want %v %v %d 7",
					h.RCode, h.Authoritative, answers, h.ID, tt.rcode, tt.aa, tt.answers)
			}
		})
	}
}

func TestServerMTUFitsTheLongestQuery(t *testing.T) {
	srv, _ := startServer(t, Native)
	if srv.MaxPacketSize() < 900 {
		t.Errorf("downstream MTU %d is unexpectedly small", srv.MaxPacketSize())
	}
}

// TestTunnelBothWays runs a client and a server over loopback UDP and moves
// packets in both directions, for both profiles.
func TestTunnelBothWays(t *testing.T) {
	for _, p := range []Profile{Native, Compat} {
		t.Run(p.Name(), func(t *testing.T) {
			srv, addr := startServer(t, p)
			client, err := NewClientConn(dialLink(t, addr), ClientConfig{Zone: mustZone(t, "t.example.com"), Profile: p})
			if err != nil {
				t.Fatal(err)
			}
			defer client.Close()
			sessions := srv.Sessions()

			const n = 40
			// Upstream: the server must see every packet, from one client.
			go func() {
				for i := 0; i < n; i++ {
					client.WriteTo([]byte(fmt.Sprintf("up %02d", i)), nil)
					time.Sleep(5 * time.Millisecond)
				}
			}()
			var from net.Addr
			seen := map[string]bool{}
			buf := make([]byte, 2048)
			sessions.SetReadDeadline(time.Now().Add(10 * time.Second))
			for len(seen) < n {
				m, a, err := sessions.ReadFrom(buf)
				if err != nil {
					t.Fatalf("server read after %d packets: %v", len(seen), err)
				}
				if from != nil && a != from {
					t.Fatalf("packets from two client addresses: %v and %v", from, a)
				}
				from = a
				seen[string(buf[:m])] = true
			}

			// Downstream: large packets, more than one per response.
			big := bytes.Repeat([]byte("d"), srv.MaxPacketSize()/3)
			var wg sync.WaitGroup
			wg.Add(1)
			go func() {
				defer wg.Done()
				for i := 0; i < n; i++ {
					sessions.WriteTo(append([]byte{byte(i)}, big...), from)
				}
			}()
			got := map[byte]bool{}
			client.SetReadDeadline(time.Now().Add(15 * time.Second))
			for len(got) < n {
				m, a, err := client.ReadFrom(buf)
				if err != nil {
					t.Fatalf("client read after %d packets: %v", len(got), err)
				}
				if _, ok := a.(transport.PeerAddr); !ok || m != len(big)+1 {
					t.Fatalf("client read %d bytes from %v", m, a)
				}
				got[buf[0]] = true
			}
			wg.Wait()
		})
	}
}

// SPDX-License-Identifier: AGPL-3.0-or-later

package carrier

import (
	"context"
	"errors"
	"net"
	"testing"
	"time"

	"github.com/iprodev/novra/internal/transport"
)

func TestParseResolver(t *testing.T) {
	good := map[string]string{
		"udp://1.2.3.4:5353": "1.2.3.4:5353",
		"8.8.8.8":            "8.8.8.8:53",
		"[2001:db8::1]:53":   "[2001:db8::1]:53",
		"2001:db8::1":        "[2001:db8::1]:53",
	}
	for in, want := range good {
		got, err := parseResolver(in)
		if err != nil || got.String() != want {
			t.Errorf("parseResolver(%q) = %v, %v; want %s", in, got, err, want)
		}
	}
	for _, bad := range []string{"", "dns.google", "doh://x/dns-query", "1.2.3.4:0", "udp://"} {
		if _, err := parseResolver(bad); !errors.Is(err, ErrBadResolver) {
			t.Errorf("parseResolver(%q) error = %v, want ErrBadResolver", bad, err)
		}
	}
}

// echoResolver answers every datagram with the same bytes.
func echoResolver(t *testing.T) *net.UDPConn {
	t.Helper()
	c, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	go func() {
		buf := make([]byte, 2048)
		for {
			n, from, err := c.ReadFrom(buf)
			if err != nil {
				return
			}
			c.WriteTo(buf[:n], from)
		}
	}()
	t.Cleanup(func() { c.Close() })
	return c
}

func TestLinkRoundRobinAndFiltering(t *testing.T) {
	a, b := echoResolver(t), echoResolver(t)
	d, err := NewDNS([]string{a.LocalAddr().String(), "udp://" + b.LocalAddr().String()})
	if err != nil {
		t.Fatal(err)
	}
	link, err := d.OpenLink(context.Background())
	if err != nil {
		t.Fatal(err)
	}
	defer link.Close()

	// A stranger's datagram must not reach the reader.
	stranger, _ := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	defer stranger.Close()
	stranger.WriteTo([]byte("spoof"), link.LocalAddr())

	for _, msg := range []string{"one", "two"} {
		if _, err := link.WriteTo([]byte(msg), nil); err != nil {
			t.Fatal(err)
		}
	}
	link.SetReadDeadline(time.Now().Add(2 * time.Second))
	got := map[string]bool{}
	buf := make([]byte, 64)
	for len(got) < 2 {
		n, from, err := link.ReadFrom(buf)
		if err != nil {
			t.Fatalf("read: %v (got %v)", err, got)
		}
		if _, ok := from.(transport.PeerAddr); !ok {
			t.Errorf("from = %v, want PeerAddr", from)
		}
		if string(buf[:n]) == "spoof" {
			t.Fatal("datagram from a non-resolver was delivered")
		}
		got[string(buf[:n])] = true
	}
}

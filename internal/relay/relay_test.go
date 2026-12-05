// SPDX-License-Identifier: AGPL-3.0-or-later

package relay

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net"
	"net/netip"
	"testing"
	"time"

	"github.com/iprodev/novra/internal/transport"
)

func TestRequestReplyRoundTrip(t *testing.T) {
	dst, _ := transport.ParseAddress("example.com:443")
	var buf bytes.Buffer
	if err := WriteRequest(&buf, dst); err != nil {
		t.Fatal(err)
	}
	got, err := ReadRequest(&buf)
	if err != nil || got != dst {
		t.Fatalf("ReadRequest = %v, %v", got, err)
	}

	WriteReply(&buf, transport.DialOK)
	if err := ReadReply(&buf); err != nil {
		t.Errorf("ReadReply(OK) = %v", err)
	}
	WriteReply(&buf, transport.DialConnectionRefused)
	if code := transport.CodeOf(ReadReply(&buf)); code != transport.DialConnectionRefused {
		t.Errorf("ReadReply code = %v", code)
	}
}

func TestReadRequestErrors(t *testing.T) {
	if _, err := ReadRequest(bytes.NewReader([]byte{2, 1})); !errors.Is(err, ErrVersion) {
		t.Errorf("wrong version: %v", err)
	}
	if _, err := ReadRequest(bytes.NewReader([]byte{1, 9})); transport.CodeOf(err) != transport.DialCommandNotSupported {
		t.Errorf("unknown command: %v", err)
	}
	if _, err := ReadRequest(bytes.NewReader([]byte{1, 1, 7, 0})); transport.CodeOf(err) != transport.DialAddrTypeUnsupported {
		t.Errorf("unknown address type: %v", err)
	}
}

func TestPolicy(t *testing.T) {
	var strict Policy
	for ip, want := range map[string]bool{
		"8.8.8.8":       true,
		"2606:4700::1":  true,
		"127.0.0.1":     false,
		"10.1.2.3":      false,
		"192.168.1.1":   false,
		"169.254.1.1":   false,
		"100.64.0.1":    false,
		"0.1.2.3":       false,
		"::1":           false,
		"fd00::1":       false,
		"::ffff:10.0.0": false,
	} {
		addr, err := netip.ParseAddr(ip)
		if err != nil {
			if want {
				t.Fatalf("bad test address %q", ip)
			}
			continue
		}
		if got := strict.AllowsIP(addr); got != want {
			t.Errorf("AllowsIP(%s) = %v, want %v", ip, got, want)
		}
	}
	if !(Policy{AllowPrivate: true}).AllowsIP(netip.MustParseAddr("127.0.0.1")) {
		t.Error("AllowPrivate should permit loopback")
	}
	ports := Policy{Ports: []uint16{443}}
	if !ports.AllowsPort(443) || ports.AllowsPort(80) || !strict.AllowsPort(5222) {
		t.Error("port policy is wrong")
	}
}

// serve runs the relay server on one end of a pipe and returns the other.
func serve(t *testing.T, s *Server) net.Conn {
	t.Helper()
	client, server := net.Pipe()
	go s.Handle(context.Background(), server)
	t.Cleanup(func() { client.Close() })
	return client
}

func TestServerRelaysAndEnforcesPolicy(t *testing.T) {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer ln.Close()
	go func() {
		for {
			c, err := ln.Accept()
			if err != nil {
				return
			}
			go func() { io.Copy(c, c); c.Close() }()
		}
	}()
	target, _ := transport.ParseAddress(ln.Addr().String())

	// The default policy refuses loopback.
	stream := serve(t, &Server{})
	if code := transport.CodeOf(Connect(stream, target)); code != transport.DialNotAllowed {
		t.Errorf("loopback with default policy: %v, want not allowed", code)
	}

	// With private addresses allowed, bytes flow both ways.
	stream = serve(t, &Server{Policy: Policy{AllowPrivate: true}})
	stream.SetDeadline(time.Now().Add(5 * time.Second))
	if err := Connect(stream, target); err != nil {
		t.Fatalf("Connect: %v", err)
	}
	go stream.Write([]byte("ping"))
	got := make([]byte, 4)
	if _, err := io.ReadFull(stream, got); err != nil || string(got) != "ping" {
		t.Errorf("echo = %q, %v", got, err)
	}

	// A closed port is reported as refused.
	closed, _ := net.Listen("tcp", "127.0.0.1:0")
	closedAddr, _ := transport.ParseAddress(closed.Addr().String())
	closed.Close()
	stream = serve(t, &Server{Policy: Policy{AllowPrivate: true}})
	if code := transport.CodeOf(Connect(stream, closedAddr)); code != transport.DialConnectionRefused {
		t.Errorf("closed port: %v, want connection refused", code)
	}
}

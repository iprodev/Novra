// SPDX-License-Identifier: AGPL-3.0-or-later

package socks5

import (
	"context"
	"io"
	"net"
	"testing"
	"time"

	"github.com/iprodev/novra/internal/transport"
)

// pipeDialer "connects" by returning one end of a pipe whose other end
// echoes, or fails with a fixed code.
type pipeDialer struct {
	fail transport.DialCode
	got  chan transport.Address
}

func (d *pipeDialer) DialStream(_ context.Context, dst transport.Address) (net.Conn, error) {
	d.got <- dst
	if d.fail != transport.DialOK {
		return nil, &transport.DialError{Code: d.fail}
	}
	a, b := net.Pipe()
	go func() { io.Copy(b, b); b.Close() }()
	return a, nil
}

func startServer(t *testing.T, d transport.StreamDialer) string {
	t.Helper()
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() { (&Server{Dialer: d}).Serve(ctx, ln); close(done) }()
	t.Cleanup(func() { cancel(); <-done })
	return ln.Addr().String()
}

func TestConnectThroughServer(t *testing.T) {
	d := &pipeDialer{got: make(chan transport.Address, 1)}
	addr := startServer(t, d)

	conn, err := net.Dial("tcp", addr)
	if err != nil {
		t.Fatal(err)
	}
	defer conn.Close()
	conn.SetDeadline(time.Now().Add(5 * time.Second))

	dst, _ := transport.ParseAddress("example.com:443")
	if err := Connect(conn, dst); err != nil {
		t.Fatalf("Connect: %v", err)
	}
	if got := <-d.got; got != dst {
		t.Errorf("server dialed %v, want %v", got, dst)
	}
	conn.Write([]byte("hello"))
	buf := make([]byte, 5)
	if _, err := io.ReadFull(conn, buf); err != nil || string(buf) != "hello" {
		t.Errorf("echo = %q, %v", buf, err)
	}
}

func TestFailureCodeReachesClient(t *testing.T) {
	d := &pipeDialer{fail: transport.DialHostUnreachable, got: make(chan transport.Address, 1)}
	addr := startServer(t, d)
	conn, err := net.Dial("tcp", addr)
	if err != nil {
		t.Fatal(err)
	}
	defer conn.Close()
	dst, _ := transport.ParseAddress("[2001:db8::1]:80")
	if code := transport.CodeOf(Connect(conn, dst)); code != transport.DialHostUnreachable {
		t.Errorf("code = %v, want host unreachable", code)
	}
}

func TestServerRejectsUnsupportedRequests(t *testing.T) {
	addr := startServer(t, &pipeDialer{got: make(chan transport.Address, 1)})

	// Only username/password offered: no acceptable method.
	conn, _ := net.Dial("tcp", addr)
	conn.Write([]byte{5, 1, 2})
	reply := make([]byte, 2)
	io.ReadFull(conn, reply)
	if reply[1] != methodNone {
		t.Errorf("method reply = %v, want 0xff", reply)
	}
	conn.Close()

	// BIND is not supported.
	conn, _ = net.Dial("tcp", addr)
	defer conn.Close()
	conn.Write([]byte{5, 1, 0})
	io.ReadFull(conn, reply)
	conn.Write([]byte{5, 2, 0, 1, 1, 2, 3, 4, 0, 80})
	rep := make([]byte, 10)
	if _, err := io.ReadFull(conn, rep); err != nil || rep[1] != byte(transport.DialCommandNotSupported) {
		t.Errorf("BIND reply = %v, %v", rep, err)
	}
}

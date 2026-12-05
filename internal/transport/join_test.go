// SPDX-License-Identifier: AGPL-3.0-or-later

package transport

import (
	"context"
	"io"
	"net"
	"testing"
	"time"
)

// tcpPair returns the two ends of a loopback TCP connection, which supports
// half-close.
func tcpPair(t *testing.T) (net.Conn, net.Conn) {
	t.Helper()
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer ln.Close()
	accepted := make(chan net.Conn, 1)
	go func() {
		c, _ := ln.Accept()
		accepted <- c
	}()
	c, err := net.Dial("tcp", ln.Addr().String())
	if err != nil {
		t.Fatal(err)
	}
	return c, <-accepted
}

func TestJoinCopiesBothWaysAndHalfCloses(t *testing.T) {
	clientApp, clientSide := tcpPair(t)
	serverSide, serverApp := tcpPair(t)

	done := make(chan error, 1)
	go func() { done <- Join(context.Background(), clientSide, serverSide) }()

	if _, err := clientApp.Write([]byte("request")); err != nil {
		t.Fatal(err)
	}
	clientApp.(*net.TCPConn).CloseWrite()

	got, err := io.ReadAll(serverApp)
	if err != nil || string(got) != "request" {
		t.Fatalf("server read %q, %v", got, err)
	}
	// The client half-closed; the server can still answer.
	if _, err := serverApp.Write([]byte("response")); err != nil {
		t.Fatal(err)
	}
	serverApp.Close()

	got, err = io.ReadAll(clientApp)
	if err != nil || string(got) != "response" {
		t.Fatalf("client read %q, %v", got, err)
	}
	if err := <-done; err != nil {
		t.Fatalf("Join: %v", err)
	}
}

func TestJoinStopsOnCancel(t *testing.T) {
	a, _ := net.Pipe()
	b, _ := net.Pipe()
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan error, 1)
	go func() { done <- Join(ctx, a, b) }()
	cancel()
	select {
	case <-done:
	case <-time.After(2 * time.Second):
		t.Fatal("Join did not return after cancel")
	}
}

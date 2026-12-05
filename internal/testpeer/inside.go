// SPDX-License-Identifier: AGPL-3.0-or-later

package testpeer

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"io"
	"net/http"
	"net/netip"
	"strings"
	"testing"

	"golang.zx2c4.com/wireguard/tun/netstack"
)

// Body is what the HTTP server inside a far end answers every GET with.
var Body = strings.Repeat("through the tunnel ", 2000)

// serveInside puts the services of a far end on its network stack, at
// 10.9.0.1: over HTTP on port 80, Body for a GET and the SHA-256 of what
// was sent for a POST; on UDP port 7 an echo in upper case; and on UDP
// port 53 something that answers every question, with the question.
func serveInside(t testing.TB, stack *netstack.Net) {
	t.Helper()
	ln, err := stack.ListenTCPAddrPort(netip.MustParseAddrPort("10.9.0.1:80"))
	if err != nil {
		t.Fatal(err)
	}
	go http.Serve(ln, http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method == http.MethodPost {
			sum := sha256.New()
			io.Copy(sum, r.Body)
			io.WriteString(w, hex.EncodeToString(sum.Sum(nil)))
			return
		}
		io.WriteString(w, Body)
	}))
	serveUDP(t, stack, 7, bytes.ToUpper)
	serveUDP(t, stack, 53, func(question []byte) []byte {
		if len(question) > 2 {
			question[2] |= 0x80 // an answer
		}
		return question
	})
}

// serveUDP answers every datagram to a port with what answer makes of it.
func serveUDP(t testing.TB, stack *netstack.Net, port uint16, answer func([]byte) []byte) {
	t.Helper()
	conn, err := stack.ListenUDPAddrPort(netip.AddrPortFrom(netip.MustParseAddr("10.9.0.1"), port))
	if err != nil {
		t.Fatal(err)
	}
	go func() {
		buf := make([]byte, 2048)
		for {
			n, from, err := conn.ReadFrom(buf)
			if err != nil {
				return
			}
			conn.WriteTo(answer(buf[:n]), from)
		}
	}()
}

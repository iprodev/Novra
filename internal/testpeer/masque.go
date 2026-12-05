// SPDX-License-Identifier: AGPL-3.0-or-later

package testpeer

import (
	"context"
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/sha256"
	"crypto/tls"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/hex"
	"encoding/pem"
	"math/big"
	"net"
	"net/http"
	"net/netip"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/quic-go/quic-go"
	"github.com/quic-go/quic-go/http3"
	"golang.zx2c4.com/wireguard/tun"
	"golang.zx2c4.com/wireguard/tun/netstack"
)

// MASQUE is a stand-in for a WARP MASQUE endpoint, built from what
// docs/protocols/warp.md says such an endpoint does: it knows its one
// device by the key of the certificate the device presents, answers the
// cf-connect-ip request, and exchanges IP packets as HTTP datagrams under
// context ID 0. It is made with an HTTP/3 server that has nothing in
// common with the client it is used to test. Behind it are the same
// services as behind WireGuard, and its one client has the address
// 10.9.0.2.
type MASQUE struct {
	// Endpoint is the UDP address the stand-in listens on. KeyPEM is its
	// public key the way the registration API gives an endpoint's, and
	// Pin the SHA-256 of that key's SubjectPublicKeyInfo, in hex.
	Endpoint string
	KeyPEM   string
	Pin      string

	device atomic.Pointer[ecdsa.PublicKey]
	tun    tun.Device
	stream atomic.Pointer[http3.Stream]
	silent atomic.Bool
	cut    atomic.Int32 // attempts still to cut short

	mu      sync.Mutex
	conns   []*quic.Conn
	wrong   []string
	names   []string // server names the handshakes asked for
	tunnels int
}

// Wrong lists what requests got wrong, in the stand-in's eyes.
func (m *MASQUE) Wrong() []string {
	m.mu.Lock()
	defer m.mu.Unlock()
	return append([]string(nil), m.wrong...)
}

// ServerNames lists the server names the handshakes asked for.
func (m *MASQUE) ServerNames() []string {
	m.mu.Lock()
	defer m.mu.Unlock()
	return append([]string(nil), m.names...)
}

// Tunnels counts the tunnels opened so far.
func (m *MASQUE) Tunnels() int {
	m.mu.Lock()
	defer m.mu.Unlock()
	return m.tunnels
}

// Silence makes the stand-in go on accepting tunnels and carry nothing
// through them, or ends that.
func (m *MASQUE) Silence(on bool) { m.silent.Store(on) }

// CutShort makes the stand-in close the next n connections that ask for a
// tunnel, with an error that is no verdict on the device.
func (m *MASQUE) CutShort(n int) { m.cut.Store(int32(n)) }

// DropConnections closes every connection, as an endpoint that restarts
// does.
func (m *MASQUE) DropConnections() {
	m.mu.Lock()
	defer m.mu.Unlock()
	for _, c := range m.conns {
		c.CloseWithError(0, "dropped")
	}
	m.conns = nil
}

// Admit makes key the key of the one device the stand-in accepts, as
// enrolling it with the API does.
func (m *MASQUE) Admit(key *ecdsa.PublicKey) { m.device.Store(key) }

// StartMASQUE starts a stand-in that accepts the device with this key, or
// none until one is admitted if it is nil.
func StartMASQUE(t testing.TB, device *ecdsa.PublicKey) *MASQUE {
	t.Helper()
	key, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	tmpl := &x509.Certificate{
		SerialNumber: big.NewInt(1),
		Subject:      pkix.Name{CommonName: "masque.cloudflareclient.com"},
		NotBefore:    time.Now().Add(-time.Hour),
		NotAfter:     time.Now().Add(time.Hour),
	}
	der, err := x509.CreateCertificate(rand.Reader, tmpl, tmpl, &key.PublicKey, key)
	if err != nil {
		t.Fatal(err)
	}
	leaf, err := x509.ParseCertificate(der)
	if err != nil {
		t.Fatal(err)
	}
	pin := sha256.Sum256(leaf.RawSubjectPublicKeyInfo)

	udp, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	device2, stack, err := netstack.CreateNetTUN([]netip.Addr{netip.MustParseAddr("10.9.0.1")}, nil, 1280)
	if err != nil {
		t.Fatal(err)
	}
	serveInside(t, stack)
	m := &MASQUE{
		Endpoint: udp.LocalAddr().String(),
		KeyPEM:   string(pem.EncodeToMemory(&pem.Block{Type: "PUBLIC KEY", Bytes: leaf.RawSubjectPublicKeyInfo})),
		Pin:      hex.EncodeToString(pin[:]),
		tun:      device2,
	}
	m.device.Store(device)

	srv := &http3.Server{
		TLSConfig: http3.ConfigureTLSConfig(&tls.Config{
			Certificates: []tls.Certificate{{Certificate: [][]byte{der}, PrivateKey: key}},
			// Any certificate is taken; the handler looks at its key.
			ClientAuth: tls.RequireAnyClientCert,
		}),
		// Packets large enough for the largest the tunnel carries.
		QUICConfig:         &quic.Config{EnableDatagrams: true, InitialPacketSize: 1350},
		EnableDatagrams:    true,
		AdditionalSettings: map[uint64]uint64{0x276: 1},
		Handler:            http.HandlerFunc(m.handle),
		ConnContext: func(ctx context.Context, c *quic.Conn) context.Context {
			m.mu.Lock()
			m.conns = append(m.conns, c)
			m.names = append(m.names, c.ConnectionState().TLS.ServerName)
			m.mu.Unlock()
			return ctx
		},
	}
	go srv.Serve(udp)
	// Packets from the services go to whichever tunnel is open.
	go func() {
		bufs := [][]byte{make([]byte, 1+1500)}
		sizes := make([]int, 1)
		for {
			if _, err := device2.Read(bufs, sizes, 1); err != nil {
				return
			}
			if str := m.stream.Load(); str != nil && !m.silent.Load() {
				bufs[0][0] = 0
				str.SendDatagram(bufs[0][:1+sizes[0]])
			}
		}
	}()
	t.Cleanup(func() {
		srv.Close()
		udp.Close()
		device2.Close()
	})
	return m
}

func (m *MASQUE) handle(w http.ResponseWriter, r *http.Request) {
	if m.cut.Add(-1) >= 0 {
		m.mu.Lock()
		last := m.conns[len(m.conns)-1]
		m.mu.Unlock()
		last.CloseWithError(0x101, "cut short") // H3_GENERAL_PROTOCOL_ERROR
		return
	}
	refuse := func(status int, what string) {
		m.mu.Lock()
		m.wrong = append(m.wrong, what)
		m.mu.Unlock()
		w.WriteHeader(status)
	}
	if r.TLS == nil || len(r.TLS.PeerCertificates) == 0 {
		refuse(http.StatusForbidden, "no client certificate")
		return
	}
	if key, ok := r.TLS.PeerCertificates[0].PublicKey.(*ecdsa.PublicKey); !ok || !key.Equal(m.device.Load()) {
		refuse(http.StatusForbidden, "a device this endpoint does not know")
		return
	}
	switch {
	case r.Method != http.MethodConnect || r.Proto != "cf-connect-ip":
		refuse(http.StatusBadRequest, "request "+r.Method+" "+r.Proto)
		return
	case r.Host != "cloudflareaccess.com" || r.URL.Path != "/":
		refuse(http.StatusBadRequest, "authority and path "+r.Host+r.URL.Path)
		return
	case r.Header.Get("Capsule-Protocol") != "?1":
		refuse(http.StatusBadRequest, "capsule-protocol "+r.Header.Get("Capsule-Protocol"))
		return
	case r.Header.Get("User-Agent") != "":
		refuse(http.StatusBadRequest, "user-agent "+r.Header.Get("User-Agent"))
		return
	}
	w.WriteHeader(http.StatusOK)
	w.(http.Flusher).Flush()
	str := w.(http3.HTTPStreamer).HTTPStream()
	m.mu.Lock()
	m.tunnels++
	m.mu.Unlock()
	// The address the device has, said the way CONNECT-IP says it: an
	// ADDRESS_ASSIGN capsule with 10.9.0.2/32.
	str.Write([]byte{0x01, 0x07, 0x00, 4, 10, 9, 0, 2, 32})
	m.stream.Store(str)
	for {
		b, err := str.ReceiveDatagram(r.Context())
		if err != nil {
			m.stream.CompareAndSwap(str, nil)
			return
		}
		if len(b) < 2 || b[0] != 0 {
			m.mu.Lock()
			m.wrong = append(m.wrong, "a datagram that is not an IP packet under context 0")
			m.mu.Unlock()
			continue
		}
		if !m.silent.Load() {
			m.tun.Write([][]byte{b}, 1)
		}
	}
}

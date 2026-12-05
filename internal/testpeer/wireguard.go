// SPDX-License-Identifier: AGPL-3.0-or-later

// Package testpeer provides far ends for tests of exits: real
// implementations of the protocols, set up to stand in for the services
// the exits are meant for.
package testpeer

import (
	"crypto/ecdh"
	"crypto/rand"
	"fmt"
	"net"
	"net/netip"
	"sync/atomic"
	"testing"

	"golang.zx2c4.com/wireguard/conn"
	"golang.zx2c4.com/wireguard/device"
	"golang.zx2c4.com/wireguard/tun/netstack"
)

// WireGuardKeys returns a new WireGuard key pair.
func WireGuardKeys(t testing.TB) (private, public []byte) {
	t.Helper()
	k, err := ecdh.X25519().GenerateKey(rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	return k.Bytes(), k.PublicKey().Bytes()
}

// reservedBind is the bind of a peer that, like a WARP endpoint, expects
// three bytes of its choosing in the reserved field of what it receives,
// and puts bytes of its own in what it sends.
type reservedBind struct {
	conn.Bind
	want  [3]byte
	wrong atomic.Int64 // messages that came with other bytes
}

func (b *reservedBind) Open(port uint16) ([]conn.ReceiveFunc, uint16, error) {
	fns, actual, err := b.Bind.Open(port)
	for i, fn := range fns {
		fns[i] = func(packets [][]byte, sizes []int, eps []conn.Endpoint) (int, error) {
			n, err := fn(packets, sizes, eps)
			for j := 0; j < n; j++ {
				if sizes[j] < 4 {
					continue
				}
				if [3]byte(packets[j][1:4]) != b.want {
					b.wrong.Add(1)
				}
				packets[j][1], packets[j][2], packets[j][3] = 0, 0, 0
			}
			return n, err
		}
	}
	return fns, actual, err
}

func (b *reservedBind) Send(bufs [][]byte, ep conn.Endpoint) error {
	for _, buf := range bufs {
		if len(buf) >= 4 {
			buf[1], buf[2], buf[3] = 0xaa, 0xbb, 0xcc
		}
	}
	return b.Bind.Send(bufs, ep)
}

// WireGuard is the far end of a tunnel: a WireGuard device at 10.9.0.1
// with the services of inside.go behind it. Its one client has the address
// 10.9.0.2.
type WireGuard struct {
	// Endpoint is the UDP address the peer listens on.
	Endpoint string
	Public   []byte
	bind     *reservedBind
}

// WrongReserved counts the messages that reached the peer without the
// reserved bytes it expects.
func (p *WireGuard) WrongReserved() int64 { return p.bind.wrong.Load() }

// StartWireGuard starts a peer that accepts the client with clientPublic
// and expects reserved in the reserved field of every message.
func StartWireGuard(t testing.TB, clientPublic []byte, reserved [3]byte) *WireGuard {
	t.Helper()
	private, public := WireGuardKeys(t)
	// A free UDP port for the peer to listen on.
	probe, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	port := probe.LocalAddr().(*net.UDPAddr).Port
	probe.Close()

	tun, stack, err := netstack.CreateNetTUN([]netip.Addr{netip.MustParseAddr("10.9.0.1")}, nil, 1280)
	if err != nil {
		t.Fatal(err)
	}
	bind := &reservedBind{Bind: conn.NewDefaultBind(), want: reserved}
	dev := device.NewDevice(tun, bind, device.NewLogger(device.LogLevelSilent, ""))
	t.Cleanup(dev.Close)
	conf := fmt.Sprintf("private_key=%x\nlisten_port=%d\npublic_key=%x\nallowed_ip=10.9.0.2/32\n", private, port, clientPublic)
	if err := dev.IpcSet(conf); err != nil {
		t.Fatal(err)
	}
	if err := dev.Up(); err != nil {
		t.Fatal(err)
	}

	serveInside(t, stack)
	return &WireGuard{Endpoint: fmt.Sprintf("127.0.0.1:%d", port), Public: public, bind: bind}
}

// SPDX-License-Identifier: AGPL-3.0-or-later

package transport

import (
	"context"
	"net"
)

// Kind is the role a stage plays in a chain.
type Kind uint8

// Stage kinds, from the bottom of a chain to the top.
const (
	KindCarrier Kind = iota + 1
	KindWire
	KindSession
	KindExit
)

// String returns the lowercase name of the kind.
func (k Kind) String() string {
	switch k {
	case KindCarrier:
		return "carrier"
	case KindWire:
		return "wire"
	case KindSession:
		return "session"
	case KindExit:
		return "exit"
	default:
		return "unknown"
	}
}

// Stage is one running layer of a chain.
type Stage interface {
	// Name is the registered name, for example "noise-kcp".
	Name() string
	// Capabilities is what the stage offers to the stage above it.
	Capabilities() Capability
	// Close releases the stage. It does not close the stage below it;
	// the chain closes stages from the top down.
	Close() error
}

// StreamDialer is implemented by stages that provide CapStream.
type StreamDialer interface {
	DialStream(ctx context.Context, dst Address) (net.Conn, error)
}

// PacketDialer is implemented by stages that provide CapDatagram.
type PacketDialer interface {
	DialPacket(ctx context.Context, dst Address) (net.PacketConn, error)
}

// SPDX-License-Identifier: AGPL-3.0-or-later

package transport

import "strings"

// Capability describes what kind of traffic a stage can carry.
type Capability uint8

const (
	// CapStream is a reliable, ordered byte stream, like TCP.
	CapStream Capability = 1 << iota
	// CapDatagram is an unreliable message service, like UDP.
	CapDatagram
)

// capabilityNames lists every capability in bit order, for String.
var capabilityNames = []struct {
	c    Capability
	name string
}{
	{CapStream, "stream"},
	{CapDatagram, "datagram"},
}

// Has reports whether c includes every capability in want.
func (c Capability) Has(want Capability) bool { return c&want == want }

// String returns the capabilities joined by "|", or "none".
func (c Capability) String() string {
	var parts []string
	for _, n := range capabilityNames {
		if c.Has(n.c) {
			parts = append(parts, n.name)
		}
	}
	if len(parts) == 0 {
		return "none"
	}
	return strings.Join(parts, "|")
}

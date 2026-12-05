// SPDX-License-Identifier: AGPL-3.0-or-later

package dnswire

import (
	"encoding/base32"
	"errors"
	"fmt"
	"strings"

	"golang.org/x/net/dns/dnsmessage"
)

const (
	// maxNameLen is the longest textual name without its trailing dot.
	maxNameLen = 253
	// maxLabelLen is the longest DNS label.
	maxLabelLen = 63
	// minUpstreamPayload is the smallest per-query capacity worth running
	// a tunnel over; zones that leave less are rejected.
	minUpstreamPayload = 50
)

// base32Encoding is RFC 4648 base32 without padding. Names are written in
// lower case and decoded case-insensitively, because resolvers may change
// the case of query names.
var base32Encoding = base32.StdEncoding.WithPadding(base32.NoPadding)

// ErrBadZone is returned by ParseZone.
var ErrBadZone = errors.New("dnswire: invalid zone")

// Zone is a validated tunnel zone: lowercase, without a trailing dot.
type Zone struct {
	name string
}

// ParseZone validates a zone name such as "t.example.com".
func ParseZone(s string) (Zone, error) {
	name := strings.TrimSuffix(strings.ToLower(s), ".")
	if name == "" {
		return Zone{}, fmt.Errorf("%w: empty", ErrBadZone)
	}
	for _, label := range strings.Split(name, ".") {
		if !validLabel(label) {
			return Zone{}, fmt.Errorf("%w: %q", ErrBadZone, s)
		}
	}
	z := Zone{name: name}
	if maxUpstreamPayload(z) < minUpstreamPayload {
		return Zone{}, fmt.Errorf("%w: %q is too long to leave room for data", ErrBadZone, s)
	}
	return z, nil
}

// String returns the zone without a trailing dot.
func (z Zone) String() string { return z.name }

func validLabel(l string) bool {
	if len(l) == 0 || len(l) > maxLabelLen || l[0] == '-' || l[len(l)-1] == '-' {
		return false
	}
	for i := 0; i < len(l); i++ {
		c := l[i]
		if !(c >= 'a' && c <= 'z' || c >= '0' && c <= '9' || c == '-') {
			return false
		}
	}
	return true
}

// nameLen returns the textual length of a name carrying n payload bytes
// under z, without the trailing dot.
func nameLen(n int, z Zone) int {
	chars := base32Encoding.EncodedLen(n)
	labels := (chars + maxLabelLen - 1) / maxLabelLen
	return chars + labels + len(z.name) // one dot after each data label
}

// maxUpstreamPayload is the largest payload, in bytes, that fits in one
// query name under z.
func maxUpstreamPayload(z Zone) int {
	n := 0
	for nameLen(n+1, z) <= maxNameLen {
		n++
	}
	return n
}

// errNameTooLong is returned when a payload does not fit in a query name.
var errNameTooLong = errors.New("dnswire: payload does not fit in a query name")

// encodeName returns the fully qualified query name carrying payload.
func encodeName(payload []byte, z Zone) (dnsmessage.Name, error) {
	if nameLen(len(payload), z) > maxNameLen {
		return dnsmessage.Name{}, errNameTooLong
	}
	enc := strings.ToLower(base32Encoding.EncodeToString(payload))
	var b strings.Builder
	b.Grow(nameLen(len(payload), z) + 1)
	for len(enc) > 0 {
		n := min(len(enc), maxLabelLen)
		b.WriteString(enc[:n])
		b.WriteByte('.')
		enc = enc[n:]
	}
	b.WriteString(z.name)
	b.WriteByte('.')
	return dnsmessage.NewName(b.String())
}

// splitName reports whether name is z or inside it, and returns the labels
// before the zone with their dots, in the original case.
func splitName(name string, z Zone) (prefix string, inZone bool) {
	name = strings.TrimSuffix(name, ".")
	if len(name) < len(z.name) || !strings.EqualFold(name[len(name)-len(z.name):], z.name) {
		return "", false
	}
	if len(name) == len(z.name) {
		return "", true
	}
	if name[len(name)-len(z.name)-1] != '.' {
		return "", false // e.g. "xt.example.com" is not inside "t.example.com"
	}
	return name[:len(name)-len(z.name)-1], true
}

// decodePrefix decodes the data labels of a query name.
func decodePrefix(prefix string) ([]byte, error) {
	enc := strings.ToUpper(strings.ReplaceAll(prefix, ".", ""))
	return base32Encoding.DecodeString(enc)
}

// SPDX-License-Identifier: AGPL-3.0-or-later

package scan

import (
	"bufio"
	"errors"
	"fmt"
	"io"
	"net/netip"
	"strings"

	"github.com/iprodev/novra/internal/carrier"
)

// DefaultLimit caps how many addresses one scan may expand to.
const DefaultLimit = 1 << 16

// ErrTooMany is returned when the input expands to more than the limit.
var ErrTooMany = errors.New("scan: too many addresses")

// ParseTargets reads resolver addresses, any number per line, separated by
// spaces or commas: an IP, IP:port, udp://IP:port, or a CIDR range meaning
// every address in it on port 53. "#" starts a comment. Duplicates are
// dropped. More than limit addresses is an error.
func ParseTargets(r io.Reader, limit int) ([]netip.AddrPort, error) {
	var out []netip.AddrPort
	seen := make(map[netip.AddrPort]bool)
	add := func(a netip.AddrPort) error {
		if seen[a] {
			return nil
		}
		if len(out) >= limit {
			return fmt.Errorf("%w: more than %d", ErrTooMany, limit)
		}
		seen[a] = true
		out = append(out, a)
		return nil
	}

	sc := bufio.NewScanner(r)
	for line := 1; sc.Scan(); line++ {
		text, _, _ := strings.Cut(sc.Text(), "#")
		for _, tok := range strings.FieldsFunc(text, func(r rune) bool { return r == ' ' || r == '\t' || r == ',' }) {
			if strings.Contains(tok, "/") && !strings.Contains(tok, "://") {
				prefix, err := netip.ParsePrefix(tok)
				if err != nil {
					return nil, fmt.Errorf("scan: line %d: %q: %v", line, tok, err)
				}
				if err := expand(prefix.Masked(), limit-len(out), add); err != nil {
					return nil, err
				}
				continue
			}
			a, err := carrier.ParseResolver(tok)
			if err != nil {
				return nil, fmt.Errorf("scan: line %d: %w", line, err)
			}
			if err := add(a); err != nil {
				return nil, err
			}
		}
	}
	return out, sc.Err()
}

// expand calls add for every usable host of p: for IPv4 ranges wider than
// /31 the network and broadcast addresses are skipped.
func expand(p netip.Prefix, room int, add func(netip.AddrPort) error) error {
	hostBits := p.Addr().BitLen() - p.Bits()
	if hostBits >= 31 || 1<<hostBits > room+2 {
		return fmt.Errorf("%w: %s is larger than the %d addresses left", ErrTooMany, p, room)
	}
	first, last := p.Addr(), p.Addr()
	for i := 0; i < (1<<hostBits)-1; i++ {
		last = last.Next()
	}
	skipEnds := p.Addr().Is4() && hostBits >= 2
	for a := first; ; a = a.Next() {
		if !(skipEnds && (a == first || a == last)) {
			if err := add(netip.AddrPortFrom(a, 53)); err != nil {
				return err
			}
		}
		if a == last {
			return nil
		}
	}
}

// SPDX-License-Identifier: AGPL-3.0-or-later

package carrier

import (
	"context"
	"encoding/json"
	"errors"
	"testing"
	"time"

	"github.com/iprodev/novra/internal/transport"
)

func TestParseResolver(t *testing.T) {
	good := map[string]string{
		"udp://1.2.3.4:5353": "1.2.3.4:5353",
		"8.8.8.8":            "8.8.8.8:53",
		"[2001:db8::1]:53":   "[2001:db8::1]:53",
		"2001:db8::1":        "[2001:db8::1]:53",
	}
	for in, want := range good {
		got, err := ParseResolver(in)
		if err != nil || got.String() != want {
			t.Errorf("ParseResolver(%q) = %v, %v; want %s", in, got, err, want)
		}
	}
	for _, bad := range []string{"", "dns.google", "doh://x/dns-query", "1.2.3.4:0", "udp://"} {
		if _, err := ParseResolver(bad); !errors.Is(err, ErrBadResolver) {
			t.Errorf("ParseResolver(%q) error = %v, want ErrBadResolver", bad, err)
		}
	}
}

func TestDNSStageOptions(t *testing.T) {
	ctx := context.Background()
	st, err := DNSSpec.New(ctx, transport.Env{}, nil,
		json.RawMessage(`{"type":"dns","resolvers":["8.8.8.8","udp://8.8.8.8:53","1.1.1.1"],"fanout":2,"timeout_ms":1500}`))
	if err != nil {
		t.Fatal(err)
	}
	d := st.(*DNS)
	if len(d.resolvers) != 2 || d.fanout != 2 || d.timeout != 1500*time.Millisecond {
		t.Errorf("parsed %+v", d)
	}
	for _, bad := range []string{
		`{"resolvers":[]}`,
		`{"resolvers":["8.8.8.8"],"fanout":-1}`,
		`{"resolvers":["8.8.8.8"],"retries":3}`,
	} {
		if _, err := DNSSpec.New(ctx, transport.Env{}, nil, json.RawMessage(bad)); err == nil {
			t.Errorf("accepted %s", bad)
		}
	}
}

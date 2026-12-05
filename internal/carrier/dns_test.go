// SPDX-License-Identifier: AGPL-3.0-or-later

package carrier

import (
	"context"
	"encoding/json"
	"testing"
	"time"

	"github.com/iprodev/novra/internal/transport"
)

func TestDNSStageOptions(t *testing.T) {
	ctx := context.Background()
	st, err := DNSSpec.New(ctx, transport.Env{}, nil,
		json.RawMessage(`{"type":"dns","resolvers":["8.8.8.8","udp://8.8.8.8:53","tcp://8.8.8.8","tls://dns.example#1.1.1.1"],"fanout":2,"timeout_ms":1500,"fingerprint":"firefox"}`))
	if err != nil {
		t.Fatal(err)
	}
	d := st.(*DNS)
	if len(d.resolvers) != 3 || d.fanout != 2 || d.timeout != 1500*time.Millisecond || d.options.Fingerprint != FingerprintFirefox {
		t.Errorf("parsed %+v", d)
	}
	for _, bad := range []string{
		`{"resolvers":[]}`,
		`{"resolvers":["8.8.8.8"],"fanout":-1}`,
		`{"resolvers":["8.8.8.8"],"retries":3}`,
		`{"resolvers":["8.8.8.8"],"fingerprint":"netscape"}`,
	} {
		if _, err := DNSSpec.New(ctx, transport.Env{}, nil, json.RawMessage(bad)); err == nil {
			t.Errorf("accepted %s", bad)
		}
	}
}

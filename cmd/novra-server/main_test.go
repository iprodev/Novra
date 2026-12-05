// SPDX-License-Identifier: AGPL-3.0-or-later

package main

import (
	"bytes"
	"context"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/iprodev/novra/internal/config"
)

func execute(args ...string) (int, string, string) {
	var out, errOut bytes.Buffer
	status := run(context.Background(), args, &out, &errOut)
	return status, out.String(), errOut.String()
}

func TestKeygenPubkeyLink(t *testing.T) {
	key := filepath.Join(t.TempDir(), "server.key")

	status, pub, stderr := execute("keygen", "-key", key)
	if status != 0 {
		t.Fatalf("keygen: %d %s", status, stderr)
	}
	if info, err := os.Stat(key); err != nil || info.Mode().Perm() != 0o600 {
		t.Fatalf("key file: %v, mode %v", err, info.Mode())
	}
	if status, _, _ := execute("keygen", "-key", key); status != 1 {
		t.Error("keygen overwrote an existing key")
	}

	if status, again, _ := execute("pubkey", "-key", key); status != 0 || again != pub {
		t.Errorf("pubkey = %q (%d), want %q", again, status, pub)
	}

	status, link, stderr := execute("link", "-zone", "t.example.com", "-key", key,
		"-resolver", "8.8.8.8", "-resolver", "udp://1.1.1.1:53", "-resolver", "tcp://9.9.9.9",
		"-resolver", "tls://dns.example#9.9.9.9", "-resolver", "https://1.1.1.1",
		"-protocol", "dnstt", "-exit", "socks5")
	if status != 0 {
		t.Fatalf("link: %d %s", status, stderr)
	}
	p, err := config.DecodeLink(strings.TrimSpace(link))
	if err != nil {
		t.Fatalf("link does not decode: %v", err)
	}
	c := p.Chains[0]
	if p.ID != "t-example-com" || c.Exit.Type != "socks5" || !strings.Contains(string(c.Session.Options), strings.TrimSpace(pub)) ||
		!strings.Contains(string(c.Wire.Options), `"compat"`) {
		t.Errorf("unexpected profile: %+v", p)
	}
	want := `"resolvers":["8.8.8.8:53","1.1.1.1:53","tcp://9.9.9.9:53","tls://dns.example#9.9.9.9","https://1.1.1.1/dns-query"]`
	if !strings.Contains(string(c.Carrier.Options), want) {
		t.Errorf("carrier options %s, want %s", c.Carrier.Options, want)
	}

	if strings.Contains(string(c.Wire.Options), "stealth") {
		t.Errorf("wire options %s mention stealth without -stealth", c.Wire.Options)
	}
	if strings.Contains(string(c.Wire.Options), "record") {
		t.Errorf("wire options %s name a record type without -record", c.Wire.Options)
	}
	status, link, stderr = execute("link", "-zone", "t.example.com", "-key", key, "-resolver", "8.8.8.8", "-stealth", "-record", "AAAA")
	if p, err := config.DecodeLink(strings.TrimSpace(link)); status != 0 || err != nil ||
		!strings.Contains(string(p.Chains[0].Wire.Options), `"stealth":true`) ||
		!strings.Contains(string(p.Chains[0].Wire.Options), `"record":"aaaa"`) {
		t.Errorf("link -stealth -record AAAA: status %d, %v, %s", status, err, stderr)
	}
	if status, _, _ := execute("link", "-zone", "t.example.com", "-key", key, "-resolver", "8.8.8.8", "-record", "null"); status == 0 {
		t.Error("link accepted an unknown record type")
	}

	// A resolver given by name needs its address.
	status, _, stderr = execute("link", "-zone", "t.example.com", "-key", key, "-resolver", "https://dns.example/dns-query")
	if status != 1 || !strings.Contains(stderr, "needs its IP address") {
		t.Errorf("link with a resolver by name only: status %d, stderr %q", status, stderr)
	}
}

func TestUsageAndValidation(t *testing.T) {
	key := filepath.Join(t.TempDir(), "server.key")
	execute("keygen", "-key", key)
	tests := []struct {
		args   []string
		status int
	}{
		{nil, 2},
		{[]string{"nope"}, 2},
		{[]string{"keygen"}, 2},
		{[]string{"link", "-zone", "t.example.com", "-key", key}, 1}, // no resolver
		{[]string{"run", "-zone", "bad..zone", "-key", key}, 1},
		{[]string{"run", "-zone", "t.example.com", "-key", key, "-mode", "pipe"}, 1}, // no upstream
		{[]string{"run", "-zone", "t.example.com", "-key", key, "-allow-ports", "x"}, 2},
		{[]string{"version"}, 0},
	}
	for _, tt := range tests {
		if status, _, _ := execute(tt.args...); status != tt.status {
			t.Errorf("novra-server %v: status %d, want %d", tt.args, status, tt.status)
		}
	}
}

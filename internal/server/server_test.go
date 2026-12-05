// SPDX-License-Identifier: AGPL-3.0-or-later

package server

import (
	"errors"
	"strings"
	"testing"

	"github.com/iprodev/novra/internal/dnswire"
	"github.com/iprodev/novra/internal/noise"
)

func TestValidate(t *testing.T) {
	priv, _, _ := noise.GenerateKey()
	good := Config{Zone: "t.example.com", PrivateKey: priv}
	if err := good.Validate(); err != nil {
		t.Fatalf("valid config rejected: %v", err)
	}
	bad := map[string]func(c *Config){
		"zone":            func(c *Config) { c.Zone = "bad..zone" },
		"key":             func(c *Config) { c.PrivateKey = []byte{1} },
		"protocol":        func(c *Config) { c.Protocol = "wireguard" },
		"mode":            func(c *Config) { c.Mode = "bridge" },
		"pipe upstream":   func(c *Config) { c.Mode = ModePipe },
		"relay upstream":  func(c *Config) { c.Upstream = "1.2.3.4:443" },
		"pipe bad target": func(c *Config) { c.Mode, c.Upstream = ModePipe, "nowhere" },
	}
	for name, mutate := range bad {
		c := good
		mutate(&c)
		if err := c.Validate(); !errors.Is(err, ErrConfig) {
			t.Errorf("%s: error = %v, want ErrConfig", name, err)
		}
	}
}

func TestClientProfile(t *testing.T) {
	_, pub, _ := noise.GenerateKey()
	p, err := ClientProfile(LinkOptions{Zone: "T.Example.com", PublicKey: pub, Resolvers: []string{"8.8.8.8"}})
	if err != nil {
		t.Fatal(err)
	}
	c := p.Chains[0]
	if p.ID != "t-example-com" || p.Name != "t.example.com" || c.Exit.Type != "relay" ||
		!strings.Contains(string(c.Wire.Options), `"native"`) || !strings.Contains(string(c.Session.Options), `"novra"`) {
		t.Errorf("profile = %+v", p)
	}
	if _, err := ClientProfile(LinkOptions{Zone: "t.example.com", PublicKey: pub}); err == nil {
		t.Error("profile without resolvers accepted")
	}
	if _, err := ClientProfile(LinkOptions{Zone: "t.example.com", PublicKey: pub[:5], Resolvers: []string{"8.8.8.8"}}); err == nil {
		t.Error("short public key accepted")
	}
}

func TestProfileIDFitsTheSchema(t *testing.T) {
	long := strings.Repeat("abcdefghi.", 15) + "com"
	z, err := dnswire.ParseZone(long)
	if err != nil {
		t.Fatal(err)
	}
	id := profileID(z)
	if len(id) > 64 || strings.HasSuffix(id, "-") {
		t.Errorf("profileID(%s) = %q", long, id)
	}
}

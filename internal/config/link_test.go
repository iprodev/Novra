// SPDX-License-Identifier: AGPL-3.0-or-later

package config

import (
	"bytes"
	"compress/flate"
	"encoding/base64"
	"errors"
	"strings"
	"testing"
)

func TestLinkRoundTrip(t *testing.T) {
	p := parseExample(t)
	link, err := EncodeLink(p)
	if err != nil {
		t.Fatalf("EncodeLink: %v", err)
	}
	if !strings.HasPrefix(link, LinkScheme) {
		t.Fatalf("link %q lacks scheme", link)
	}

	got, err := DecodeLink("  " + strings.ToUpper(LinkScheme) + link[len(LinkScheme):] + "\n")
	if err != nil {
		t.Fatalf("DecodeLink: %v", err)
	}
	if got.ID != p.ID || got.Name != p.Name || len(got.Chains) != len(p.Chains) {
		t.Errorf("decoded %+v, want %+v", got, p)
	}
	if got.Chains[0].Wire == nil || got.Chains[0].Wire.Type != "dns" {
		t.Errorf("wire stage lost: %+v", got.Chains[0])
	}
}

func TestEncodeLinkValidates(t *testing.T) {
	p := parseExample(t)
	p.ID = ""
	if _, err := EncodeLink(p); !errors.Is(err, ErrInvalid) {
		t.Errorf("EncodeLink of invalid profile error = %v, want ErrInvalid", err)
	}
}

func deflateLink(t *testing.T, payload []byte) string {
	t.Helper()
	var buf bytes.Buffer
	w, err := flate.NewWriter(&buf, flate.BestCompression)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := w.Write(payload); err != nil {
		t.Fatal(err)
	}
	if err := w.Close(); err != nil {
		t.Fatal(err)
	}
	return LinkScheme + base64.RawURLEncoding.EncodeToString(buf.Bytes())
}

func TestDecodeLinkRejects(t *testing.T) {
	tests := map[string]string{
		"no scheme":       "https://example.com",
		"short":           "nov",
		"bad base64":      LinkScheme + "!!!",
		"not deflate":     LinkScheme + base64.RawURLEncoding.EncodeToString([]byte("plain text")),
		"not json":        deflateLink(t, []byte("not json")),
		"unknown field":   deflateLink(t, []byte(`{"schema":1,"id":"a","name":"a","chains":[],"extra":1}`)),
		"invalid profile": deflateLink(t, []byte(`{"schema":1,"id":"a","name":"a","chains":[]}`)),
		"too large":       deflateLink(t, bytes.Repeat([]byte(" "), MaxLinkProfileSize+1)),
	}
	for name, link := range tests {
		t.Run(name, func(t *testing.T) {
			if _, err := DecodeLink(link); !errors.Is(err, ErrBadLink) {
				t.Fatalf("DecodeLink error = %v, want ErrBadLink", err)
			}
		})
	}
}

func FuzzDecodeLink(f *testing.F) {
	seed := Profile{Schema: SchemaVersion, ID: "seed", Name: "seed", Chains: []Chain{{
		Exit:    Stage{Type: "relay"},
		Carrier: Stage{Type: "direct"},
	}}}
	link, err := EncodeLink(seed)
	if err != nil {
		f.Fatalf("EncodeLink(seed): %v", err)
	}
	f.Add(link)
	f.Add(LinkScheme)
	f.Add(LinkScheme + "AAAA")

	f.Fuzz(func(t *testing.T, link string) {
		got, err := DecodeLink(link)
		if err != nil {
			return
		}
		if err := got.Validate(); err != nil {
			t.Fatalf("DecodeLink returned an invalid profile: %v", err)
		}
	})
}

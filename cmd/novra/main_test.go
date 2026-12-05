// SPDX-License-Identifier: AGPL-3.0-or-later

package main

import (
	"bytes"
	"context"
	"net"
	"strings"
	"testing"

	"github.com/iprodev/novra/internal/config"
	"github.com/iprodev/novra/internal/noise"
	"github.com/iprodev/novra/internal/server"
)

const profileJSON = `{"schema":1,"id":"cli","name":"CLI test","chains":[
  {"exit":{"type":"relay"},"carrier":{"type":"direct"}}]}`

func execute(stdin string, args ...string) (status int, stdout, stderr string) {
	var out, errOut bytes.Buffer
	status = run(context.Background(), args, strings.NewReader(stdin), &out, &errOut)
	return status, out.String(), errOut.String()
}

func TestLinkEncodeDecode(t *testing.T) {
	status, link, stderr := execute(profileJSON, "link", "encode", "-")
	if status != 0 {
		t.Fatalf("encode status %d, stderr %q", status, stderr)
	}
	link = strings.TrimSpace(link)
	if !strings.HasPrefix(link, "novra://") {
		t.Fatalf("encode printed %q", link)
	}

	status, decoded, stderr := execute("", "link", "decode", link)
	if status != 0 {
		t.Fatalf("decode status %d, stderr %q", status, stderr)
	}
	if !strings.Contains(decoded, `"id": "cli"`) || !strings.Contains(decoded, `"type": "relay"`) {
		t.Errorf("decode printed %s", decoded)
	}
}

func TestStatuses(t *testing.T) {
	tests := []struct {
		args   []string
		stdin  string
		status int
	}{
		{nil, "", 2},
		{[]string{"nope"}, "", 2},
		{[]string{"link"}, "", 2},
		{[]string{"link", "decode"}, "", 2},
		{[]string{"link", "rotate", "x"}, "", 2},
		{[]string{"link", "decode", "novra://???"}, "", 1},
		{[]string{"link", "encode", "-"}, "{", 1},
		{[]string{"version"}, "", 0},
		{[]string{"help"}, "", 0},
		{[]string{"connect"}, "", 2},
		{[]string{"connect", "-listen", "0.0.0.0:1080", "novra://x"}, "", 1},
		{[]string{"connect", "-auth", "nopassword", "novra://x"}, "", 2},
		{[]string{"connect", "-auth", ":secret", "novra://x"}, "", 2},
		// With a password a network address is allowed; the link is what fails.
		{[]string{"connect", "-listen", "0.0.0.0:1080", "-auth", "me:secret", "novra://not-a-link"}, "", 1},
		{[]string{"connect", "novra://not-a-link"}, "", 1},
	}
	for _, tt := range tests {
		if status, _, _ := execute(tt.stdin, tt.args...); status != tt.status {
			t.Errorf("novra %v: status %d, want %d", tt.args, status, tt.status)
		}
	}
}

func TestScanWritesTheBestResolversIntoTheLink(t *testing.T) {
	priv, pub, err := noise.GenerateKey()
	if err != nil {
		t.Fatal(err)
	}
	conn, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() {
		server.Serve(ctx, server.Config{Zone: "t.example.com", PrivateKey: priv}, conn, ln)
		close(done)
	}()
	defer func() { cancel(); <-done }()

	// The tunnel server itself works as a "resolver", over UDP and over
	// TCP; the third one is silent.
	silent, _ := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	defer silent.Close()
	p, err := server.ClientProfile(server.LinkOptions{Zone: "t.example.com", PublicKey: pub, Resolvers: []string{"8.8.8.8"}})
	if err != nil {
		t.Fatal(err)
	}
	link, _ := config.EncodeLink(p)
	overTCP := "tcp://" + ln.Addr().String()
	list := conn.LocalAddr().String() + "\n" + silent.LocalAddr().String() + "  # silent\n" + overTCP + "\n"

	status, out, stderr := execute(list, "scan", "-link", link, "-top", "3", "-timeout", "2s", "-")
	if status != 0 {
		t.Fatalf("scan: %d %s", status, stderr)
	}
	if !strings.Contains(stderr, "2 of 3 resolvers can carry the tunnel") {
		t.Errorf("stderr: %s", stderr)
	}
	lines := strings.Split(strings.TrimSpace(out), "\n")
	newLink := lines[len(lines)-1]
	got, err := config.DecodeLink(newLink)
	if err != nil {
		t.Fatalf("output link: %v\n%s", err, out)
	}
	if opts := string(got.Chains[0].Carrier.Options); !strings.Contains(opts, `"`+conn.LocalAddr().String()+`"`) ||
		!strings.Contains(opts, `"`+overTCP+`"`) || strings.Contains(opts, "8.8.8.8") {
		t.Errorf("resolvers in the new link: %s", opts)
	}

	if status, _, _ := execute("", "scan", "-zone", "t.example.com", "-top", "1", "-"); status != 2 {
		t.Errorf("-top without -link: status %d, want 2", status)
	}
}

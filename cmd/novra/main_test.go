// SPDX-License-Identifier: AGPL-3.0-or-later

package main

import (
	"bytes"
	"context"
	"crypto/ecdsa"
	"crypto/x509"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"io"
	"log/slog"
	"net"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"github.com/iprodev/novra/internal/config"
	"github.com/iprodev/novra/internal/noise"
	"github.com/iprodev/novra/internal/relay"
	"github.com/iprodev/novra/internal/server"
	"github.com/iprodev/novra/internal/testpeer"
	"github.com/iprodev/novra/internal/transport"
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

func TestSlipsAtTheCommandLineAreNamed(t *testing.T) {
	// A command line that is not understood gets the part of the usage
	// text about its command, and then, last, what is wrong with it: on a
	// phone the last lines are the ones still on the screen.
	for name, c := range map[string]struct {
		args   []string
		about  string // what the usage shown is about
		reason string
	}{
		"a dash that a keyboard changed": {[]string{"warp", "register", "\u2013masque"}, "novra warp register",
			"novra: \"\u2013masque\" begins with a dash that is not the minus sign; keyboards change it. Type -masque"},
		"a word too many":           {[]string{"warp", "register", "masque"}, "novra warp register", `novra: unexpected argument "masque"`},
		"an option misspelt":        {[]string{"warp", "register", "-masqe"}, "novra warp register", "novra: there is no option -masqe"},
		"half a command":            {[]string{"warp"}, "novra warp register", "novra: say register or scan"},
		"a command that is not one": {[]string{"warp", "status"}, "novra warp scan", `novra: there is no command "warp status"`},
		"no link":                   {[]string{"connect", "-v"}, "novra connect", "novra: the link is missing"},
		"an option after the link":  {[]string{"connect", "novra://x", "-v"}, "novra connect", "novra: -v comes too late: options go right after the command"},
		"no file of resolvers":      {[]string{"scan", "-zone", "t.example.com"}, "novra scan", "novra: the file of resolvers is missing"},
		"nothing to decode":         {[]string{"link", "decode"}, "novra link decode", "novra: what to decode is missing"},
		"an unknown command":        {[]string{"conect", "novra://x"}, "novra version", `novra: there is no command "conect"`},
	} {
		status, out, stderr := execute("", c.args...)
		if status != 2 || out != "" {
			t.Errorf("%s: status %d, output %q", name, status, out)
		}
		if !strings.HasPrefix(stderr, "usage:\n") || !strings.Contains(stderr, "  "+c.about) || !strings.HasSuffix(stderr, "\n\n"+c.reason+"\n") {
			t.Errorf("%s:\n%s", name, stderr)
		}
	}
	// The usage shown for a command is that command's, not all of it.
	if _, _, stderr := execute("", "warp", "register", "x"); strings.Contains(stderr, "novra connect") || strings.Contains(stderr, "resolvers:") {
		t.Errorf("the usage shown for one command:\n%s", stderr)
	}
	// Without arguments, and for help, it is all of the usage text and
	// nothing after it.
	if status, _, stderr := execute(""); status != 2 || stderr != usage {
		t.Errorf("no arguments: status %d\n%s", status, stderr)
	}
	if status, out, stderr := execute("", "help"); status != 0 || out != usage || stderr != "" {
		t.Errorf("help: status %d", status)
	}

	// A link keeps working when it comes wrapped in the quotation marks a
	// phone's keyboard makes of the ones that were typed.
	link, err := config.EncodeLink(config.Profile{Schema: config.SchemaVersion, ID: "cli", Name: "CLI test", Chains: []config.Chain{
		{Exit: config.Stage{Type: "relay"}, Carrier: config.Stage{Type: "direct"}},
	}})
	if err != nil {
		t.Fatal(err)
	}
	for _, wrapped := range []string{"\u2018" + link + "\u2019", "\u201c" + link + "\u201d", "'" + link + "'", " " + link + "\n"} {
		if status, out, stderr := execute("", "link", "decode", wrapped); status != 0 || !strings.Contains(out, `"id": "cli"`) {
			t.Errorf("link decode %q: status %d, %s", wrapped[:12], status, stderr)
		}
		// Where a link or a file may be given, it is still taken for
		// the link it is.
		if p, err := loadProfile(wrapped, nil); err != nil || p.ID != "cli" {
			t.Errorf("a link given as %q: %v", wrapped[:12], err)
		}
	}
}

// warpAnswer is what the registration API answers with, as far as novra
// reads it.
const warpAnswer = `{"id": "device-1", "token": "secret-token",
  "config": {"client_id": "AQID",
    "peers": [{"public_key": "bmXOC+F1FxEMF9dyiK2H5/1SUtzH0JuVo51h2wPfgyo=", "endpoint": {"v4": "162.159.192.5:0"}}],
    "interface": {"addresses": {"v4": "172.16.0.2", "v6": "2606:4700:110:8a36:df92:102a:9602:fa18"}}}}`

func TestWarpRegister(t *testing.T) {
	var calls atomic.Int64
	api := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		calls.Add(1)
		io.WriteString(w, warpAnswer)
	}))
	defer api.Close()

	// Straight from this network.
	status, out, stderr := execute("", "warp", "register", "-api", api.URL)
	if status != 0 {
		t.Fatalf("warp register: %d %s", status, stderr)
	}
	if !strings.Contains(stderr, "terms of service") || !strings.Contains(stderr, "do not share") {
		t.Errorf("stderr: %s", stderr)
	}
	p, err := config.DecodeLink(strings.TrimSpace(out))
	if err != nil {
		t.Fatalf("output link: %v\n%s", err, out)
	}
	c := p.Chains[0]
	var wg struct {
		PrivateKey string   `json:"private_key"`
		Endpoint   string   `json:"endpoint"`
		Addresses  []string `json:"addresses"`
		Reserved   []int    `json:"reserved"`
	}
	if err := json.Unmarshal(c.Exit.Options, &wg); err != nil {
		t.Fatal(err)
	}
	if c.Exit.Type != "warp-wg" || c.Carrier.Type != "direct" || len(c.Via) != 0 || c.Session != nil ||
		len(wg.PrivateKey) != 44 || wg.Endpoint != "162.159.192.5:2408" || len(wg.Addresses) != 2 ||
		len(wg.Reserved) != 3 || wg.Reserved[2] != 3 {
		t.Errorf("profile %+v with WireGuard options %+v", p, wg)
	}
	// Another endpoint than the one the API names.
	status, out, _ = execute("", "warp", "register", "-api", api.URL, "-endpoint", "188.114.96.1:894")
	if p, err := config.DecodeLink(strings.TrimSpace(out)); status != 0 || err != nil ||
		!strings.Contains(string(p.Chains[0].Exit.Options), `"endpoint":"188.114.96.1:894"`) {
		t.Errorf("warp register -endpoint: status %d, %v", status, err)
	}

	// Through the tunnel of another link: the registration itself goes
	// through it, and the new link puts WARP on top of its relay exit.
	priv, pub, err := noise.GenerateKey()
	if err != nil {
		t.Fatal(err)
	}
	conn, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() {
		server.Serve(ctx, server.Config{
			Zone: "t.example.com", PrivateKey: priv, Policy: relay.Policy{AllowPrivate: true},
		}, conn, nil)
		close(done)
	}()
	defer func() { cancel(); <-done }()
	tunnel, err := server.ClientProfile(server.LinkOptions{Zone: "t.example.com", PublicKey: pub, Resolvers: []string{conn.LocalAddr().String()}})
	if err != nil {
		t.Fatal(err)
	}
	link, _ := config.EncodeLink(tunnel)
	before := calls.Load()
	status, out, stderr = execute("", "warp", "register", "-api", api.URL, "-over", link)
	if status != 0 {
		t.Fatalf("warp register -over: %d %s", status, stderr)
	}
	if calls.Load() != before+2 {
		t.Errorf("%d API calls through the tunnel, want 2", calls.Load()-before)
	}
	p, err = config.DecodeLink(strings.TrimSpace(out))
	if err != nil {
		t.Fatal(err)
	}
	c = p.Chains[0]
	if c.Exit.Type != "warp-wg" || len(c.Via) != 1 || c.Via[0].Type != "relay" || c.Session == nil || c.Wire == nil ||
		c.Carrier.Type != "dns" || p.ID != "warp-t-example-com" {
		t.Errorf("profile over a tunnel: %+v", p)
	}

	// A link that ends in the socks5 exit cannot carry WARP.
	socksTunnel, _ := server.ClientProfile(server.LinkOptions{
		Zone: "t.example.com", PublicKey: pub, Exit: "socks5", Resolvers: []string{"8.8.8.8"},
	})
	link, _ = config.EncodeLink(socksTunnel)
	if status, _, stderr := execute("", "warp", "register", "-api", api.URL, "-over", link); status != 1 || !strings.Contains(stderr, "relay exit") {
		t.Errorf("warp register over a socks5 link: status %d, %s", status, stderr)
	}
	for _, args := range [][]string{{"warp"}, {"warp", "status"}, {"warp", "register", "extra"}, {"warp", "register", "-endpoint", "nowhere"}} {
		if status, _, _ := execute("", args...); status != 2 {
			t.Errorf("novra %v: status %d, want 2", args, status)
		}
	}
}

func TestWarpRegisterMASQUE(t *testing.T) {
	// A stand-in for a MASQUE endpoint, and an API that enrols with it
	// the key it is sent and names it the way the real one names its
	// endpoints.
	peer := testpeer.StartMASQUE(t, nil)
	var requests []string
	api := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var body struct {
			Key        string `json:"key"`
			TunnelType string `json:"tunnel_type"`
		}
		json.NewDecoder(r.Body).Decode(&body)
		requests = append(requests, r.Method+" "+body.TunnelType)
		if r.Method != http.MethodPatch || body.TunnelType != "masque" {
			io.WriteString(w, warpAnswer)
			return
		}
		der, _ := base64.StdEncoding.DecodeString(body.Key)
		key, err := x509.ParsePKIXPublicKey(der)
		if err != nil {
			w.WriteHeader(http.StatusBadRequest)
			return
		}
		peer.Admit(key.(*ecdsa.PublicKey))
		answer, _ := json.Marshal(map[string]any{"id": "device-1", "config": map[string]any{
			"peers":     []any{map[string]any{"public_key": peer.KeyPEM, "endpoint": map[string]string{"v4": "162.159.198.2:0"}}},
			"interface": map[string]any{"addresses": map[string]string{"v4": "10.9.0.2"}},
		}})
		w.Write(answer)
	}))
	defer api.Close()

	status, out, stderr := execute("", "warp", "register", "-masque", "-api", api.URL)
	if status != 0 {
		t.Fatalf("warp register -masque: %d %s", status, stderr)
	}
	if got := strings.Join(requests, ", "); got != "POST wireguard, PATCH , PATCH masque" {
		t.Errorf("API requests: %s", got)
	}
	for _, want := range []string{"terms of service", "do not share", "not yet against Cloudflare"} {
		if !strings.Contains(stderr, want) {
			t.Errorf("stderr lacks %q: %s", want, stderr)
		}
	}
	p, err := config.DecodeLink(strings.TrimSpace(out))
	if err != nil {
		t.Fatalf("output link: %v\n%s", err, out)
	}
	c := p.Chains[0]
	var options map[string]any
	if err := json.Unmarshal(c.Exit.Options, &options); err != nil {
		t.Fatal(err)
	}
	// The link has the MASQUE endpoint on port 443, the address MASQUE
	// gave, the endpoint's key as a pin, and nothing of WireGuard: with
	// the stage's type and the device's key, that is five options.
	if c.Exit.Type != "warp-masque" || c.Carrier.Type != "direct" || len(c.Via) != 0 || p.ID != "warp-masque" || p.Name != "WARP (MASQUE)" ||
		options["endpoint"] != "162.159.198.2:443" || fmt.Sprint(options["addresses"]) != "[10.9.0.2]" ||
		fmt.Sprint(options["pins"]) != "["+peer.Pin+"]" || len(options) != 5 {
		t.Errorf("profile %s over %s with options %v", p.ID, c.Carrier.Type, options)
	}

	// With the endpoint where the stand-in is, the link connects: the key
	// in it is the one that was enrolled, and the pin is the stand-in's.
	status, out, stderr = execute("", "warp", "register", "-masque", "-api", api.URL, "-endpoint", peer.Endpoint)
	if status != 0 {
		t.Fatalf("warp register -masque -endpoint: %d %s", status, stderr)
	}
	if p, err = config.DecodeLink(strings.TrimSpace(out)); err != nil {
		t.Fatal(err)
	}
	// The stand-in's resolver is not where WARP's are.
	json.Unmarshal(p.Chains[0].Exit.Options, &options)
	options["dns"] = []string{"10.9.0.1"}
	p.Chains[0].Exit.Options, _ = json.Marshal(options)
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	ch, err := buildFirst(ctx, p, slog.New(slog.DiscardHandler))
	if err != nil {
		t.Fatalf("connecting with the link: %v", err)
	}
	defer ch.Close()
	dialer, err := ch.Dialer()
	if err != nil {
		t.Fatal(err)
	}
	dst, _ := transport.ParseAddress("10.9.0.1:80")
	conn, err := dialer.DialStream(ctx, dst)
	if err != nil {
		t.Fatal(err)
	}
	defer conn.Close()
	conn.SetDeadline(time.Now().Add(10 * time.Second))
	io.WriteString(conn, "GET / HTTP/1.0\r\n\r\n")
	answer, _ := io.ReadAll(conn)
	if !strings.HasSuffix(string(answer), testpeer.Body) {
		t.Errorf("%d bytes through the link's tunnel", len(answer))
	}
	if wrong := peer.Wrong(); len(wrong) != 0 {
		t.Errorf("the endpoint objected: %v", wrong)
	}

	// A device registered again has a key the endpoint has not seen in
	// the old link's place; the old link is turned away.
	if status, _, _ := execute("", "warp", "register", "-masque", "-api", api.URL); status != 0 {
		t.Fatal("registering again")
	}
	if ch, err := buildFirst(ctx, p, slog.New(slog.DiscardHandler)); err == nil {
		ch.Close()
		t.Error("a link whose key is no longer enrolled connected")
	}

	// The scan is for WireGuard, and says so.
	link, _ := config.EncodeLink(p)
	if status, _, stderr := execute("", "warp", "scan", link); status != 1 || !strings.Contains(stderr, "over MASQUE") {
		t.Errorf("warp scan with a MASQUE link: status %d, %s", status, stderr)
	}
}

func TestWarpScan(t *testing.T) {
	private, public := testpeer.WireGuardKeys(t)
	peer := testpeer.StartWireGuard(t, public, [3]byte{1, 2, 3})
	silent, err := net.ListenUDP("udp", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		t.Fatal(err)
	}
	defer silent.Close()

	// A WARP link whose endpoint does not answer.
	options, _ := json.Marshal(map[string]any{
		"private_key":     base64.StdEncoding.EncodeToString(private),
		"peer_public_key": base64.StdEncoding.EncodeToString(peer.Public),
		"endpoint":        "127.0.0.1:1",
		"addresses":       []string{"10.9.0.2"},
		"reserved":        []int{1, 2, 3},
	})
	profile := config.Profile{Schema: config.SchemaVersion, ID: "warp", Name: "WARP", Chains: []config.Chain{{
		Exit: config.Stage{Type: "warp-wg", Options: options}, Carrier: config.Stage{Type: "direct"},
	}}}
	link, err := config.EncodeLink(profile)
	if err != nil {
		t.Fatal(err)
	}

	list := silent.LocalAddr().String() + "\n" + peer.Endpoint + "  # the one that answers\n"
	status, out, stderr := execute(list, "warp", "scan", "-set", "-all", "-timeout", "500ms", link, "-")
	if status != 0 {
		t.Fatalf("warp scan: %d %s", status, stderr)
	}
	if !strings.Contains(stderr, "1 of 2 endpoints answered") || !strings.Contains(out, "ok    "+peer.Endpoint) ||
		!strings.Contains(out, "fail  "+silent.LocalAddr().String()) {
		t.Errorf("stderr: %s\nstdout: %s", stderr, out)
	}
	lines := strings.Split(strings.TrimSpace(out), "\n")
	got, err := config.DecodeLink(lines[len(lines)-1])
	if err != nil {
		t.Fatalf("output link: %v", err)
	}
	if opts := string(got.Chains[0].Exit.Options); !strings.Contains(opts, `"endpoint":"`+peer.Endpoint+`"`) ||
		!strings.Contains(opts, `"reserved":[1,2,3]`) || !strings.Contains(opts, `"addresses":["10.9.0.2"]`) {
		t.Errorf("new link's WireGuard options: %s", opts)
	}
	if n := peer.WrongReserved(); n != 0 {
		t.Errorf("%d probes reached the peer without the link's reserved bytes", n)
	}

	// Nothing answers: the link is left alone, and that is an error.
	if status, out, stderr := execute(silent.LocalAddr().String(), "warp", "scan", "-set", "-timeout", "200ms", link, "-"); status != 1 ||
		!strings.Contains(stderr, "no endpoint answered") || strings.Contains(out, "novra://") {
		t.Errorf("scan with no answer: status %d, %s", status, stderr)
	}
	// A link through a tunnel has nothing to scan from here, nor has one
	// without WARP.
	profile.Chains[0].Via = []config.Stage{{Type: "relay"}}
	tunnelled, _ := config.EncodeLink(profile)
	if status, _, stderr := execute("", "warp", "scan", tunnelled); status != 1 || !strings.Contains(stderr, "through a tunnel") {
		t.Errorf("scan of a link through a tunnel: status %d, %s", status, stderr)
	}
	for _, args := range [][]string{{"warp", "scan"}, {"warp", "scan", "-n", "-1", link}, {"warp", "scan", link, "a", "b"}} {
		if status, _, _ := execute("", args...); status != 2 {
			t.Errorf("novra %v: status %d, want 2", args[:2], status)
		}
	}
}

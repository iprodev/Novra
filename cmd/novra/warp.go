// SPDX-License-Identifier: AGPL-3.0-or-later

package main

import (
	"bytes"
	"context"
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/x509"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"log/slog"
	"net"
	"strings"
	"time"

	"github.com/iprodev/novra/internal/carrier"
	"github.com/iprodev/novra/internal/cli"
	"github.com/iprodev/novra/internal/config"
	"github.com/iprodev/novra/internal/exit"
	"github.com/iprodev/novra/internal/transport"
	"github.com/iprodev/novra/internal/warp"
)

// warpCmd handles "novra warp".
func warpCmd(ctx context.Context, args []string, stdin io.Reader, stdout, stderr io.Writer) error {
	if len(args) == 0 {
		return cli.Bad("say register or scan")
	}
	switch args[0] {
	case "register":
		return warpRegister(ctx, args[1:], stdin, stdout, stderr)
	case "scan":
		return warpScan(ctx, args[1:], stdin, stdout, stderr)
	}
	return cli.Bad("there is no command %q", "warp "+args[0])
}

// warpRegister registers a device and prints a link that exits through it:
// one device and one link, with an exit for each of the two tunnels WARP
// speaks.
func warpRegister(ctx context.Context, args []string, stdin io.Reader, stdout, stderr io.Writer) error {
	fs := flag.NewFlagSet("warp register", flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	over := fs.String("over", "", "")
	endpoint := fs.String("endpoint", "", "")
	api := fs.String("api", warp.DefaultAPI, "")
	masqueFirst := fs.Bool("masque", false, "")
	if err := cli.Parse(fs, args, 0, 0, ""); err != nil {
		return err
	}
	if *endpoint != "" {
		if _, err := transport.ParseAddress(*endpoint); err != nil {
			return fmt.Errorf("%w: -endpoint: %v", errUsage, err)
		}
	}

	// The chain WARP is reached through: nothing but the network, or the
	// tunnel of another link.
	client := &warp.Client{BaseURL: *api}
	below := config.Chain{Carrier: config.Stage{Type: carrier.DirectName}}
	id, name := "warp", "WARP"
	if *over != "" {
		p, err := loadProfile(*over, stdin)
		if err != nil {
			return err
		}
		below = p.Chains[0]
		if below.Exit.Type != exit.RelayName {
			return fmt.Errorf("-over: the link ends in the %s exit; WARP needs the relay exit, which carries datagrams", below.Exit.Type)
		}
		// Register through the tunnel as well: where it is needed, the
		// API is usually out of reach too.
		ch, err := buildFirst(ctx, p, slog.New(slog.NewTextHandler(stderr, &slog.HandlerOptions{Level: slog.LevelWarn})))
		if err != nil {
			return err
		}
		defer ch.Close()
		dialer, err := ch.Dialer()
		if err != nil {
			return err
		}
		client.Dial = func(ctx context.Context, _, addr string) (net.Conn, error) {
			dst, err := transport.ParseAddress(addr)
			if err != nil {
				return nil, err
			}
			return dialer.DialStream(ctx, dst)
		}
		below.Via = append([]config.Stage{below.Exit}, below.Via...)
		id, name = "warp-"+p.ID, "WARP over "+p.Name
	}
	if *masqueFirst {
		id, name = strings.Replace(id, "warp", "warp-masque", 1), strings.Replace(name, "WARP", "WARP (MASQUE first)", 1)
	}
	if len(id) > 64 {
		id = id[:64]
	}

	fmt.Fprintln(stderr, "registering a new WARP device; this accepts Cloudflare's terms of service for WARP")
	device, err := client.Register(ctx)
	if err != nil {
		return err
	}
	// The device's name at the API goes into both exits: Cloudflare
	// knows a device by one key at a time, and it is what lets the exit
	// that is used bring the device over to its tunnel.
	named := map[string]any{"id": device.ID, "token": device.Token}
	if *api != warp.DefaultAPI {
		named["api"] = *api
	}
	inside := make([]string, len(device.Addresses))
	for i, a := range device.Addresses {
		inside[i] = a.String()
	}
	wireGuard := map[string]any{
		"private_key":     base64.StdEncoding.EncodeToString(device.PrivateKey),
		"peer_public_key": base64.StdEncoding.EncodeToString(device.PeerPublicKey),
		"reserved":        []int{int(device.Reserved[0]), int(device.Reserved[1]), int(device.Reserved[2])},
		"endpoint":        device.Endpoint.String(),
		"addresses":       inside,
		"device":          named,
	}

	// The second key, for MASQUE. Enrolling it now tells where the MASQUE
	// endpoint is and which key it presents; the device is then brought
	// back to WireGuard, unless MASQUE is what the link is to try first.
	// Neither step is needed for the link to work: an exit that finds
	// the device on the other tunnel asks the API itself.
	key, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		return err
	}
	private, err := x509.MarshalPKCS8PrivateKey(key)
	if err != nil {
		return err
	}
	viaMASQUE := map[string]any{
		"private_key": base64.StdEncoding.EncodeToString(private),
		"endpoint":    warp.DefaultMASQUEEndpoint.String(),
		"addresses":   inside,
		"device":      named,
	}
	onMASQUE := false
	if m, err := client.EnrollMASQUE(ctx, device.ID, device.Token, key); err != nil {
		if ctx.Err() != nil {
			return ctx.Err()
		}
		fmt.Fprintf(stderr, "the MASQUE key could not be enrolled now (%v); the MASQUE exit asks again when it is used\n", err)
	} else {
		onMASQUE = true
		viaMASQUE["endpoint"] = m.Endpoint.String()
		addresses := make([]string, len(m.Addresses))
		for i, a := range m.Addresses {
			addresses[i] = a.String()
		}
		viaMASQUE["addresses"] = addresses
		if m.EndpointPin != nil {
			viaMASQUE["pins"] = []string{hex.EncodeToString(m.EndpointPin)}
		}
	}
	if onMASQUE && !*masqueFirst {
		public, err := device.PublicKey()
		if err != nil {
			return err
		}
		if err := client.EnrollWireGuard(ctx, device.ID, device.Token, public); err != nil {
			if ctx.Err() != nil {
				return ctx.Err()
			}
			fmt.Fprintf(stderr, "the device could not be brought back to WireGuard now (%v); the WireGuard exit asks again when it is used\n", err)
		}
	}

	// One chain for each exit, the one to try first in front.
	first, second := config.Stage{Type: exit.WarpWGName}, config.Stage{Type: exit.WarpMASQUEName}
	firstOptions, secondOptions := wireGuard, viaMASQUE
	if *masqueFirst {
		first, second = second, first
		firstOptions, secondOptions = secondOptions, firstOptions
	}
	if *endpoint != "" {
		firstOptions["endpoint"] = *endpoint
	}
	if first.Options, err = json.Marshal(firstOptions); err != nil {
		return err
	}
	if second.Options, err = json.Marshal(secondOptions); err != nil {
		return err
	}
	profile := config.Profile{Schema: config.SchemaVersion, ID: id, Name: name}
	for _, stage := range []config.Stage{first, second} {
		c := below
		c.Exit = stage
		profile.Chains = append(profile.Chains, c)
	}
	if err := profile.Validate(); err != nil {
		return err
	}
	link, err := config.EncodeLink(profile)
	if err != nil {
		return err
	}
	fmt.Fprintf(stderr, "the link reaches WARP over %s and, where that does not connect, over %s\n", tunnelName(first.Type), tunnelName(second.Type))
	fmt.Fprintln(stderr, "it holds this device's keys: it is yours alone, do not share it")
	_, err = fmt.Fprintln(stdout, link)
	return err
}

// tunnelName is what a WARP exit's tunnel is called in what people read.
func tunnelName(stage string) string {
	if stage == exit.WarpMASQUEName {
		return "MASQUE"
	}
	return "WireGuard"
}

// warpScan probes WARP endpoints with the device of a link and can write
// the fastest into the link.
func warpScan(ctx context.Context, args []string, stdin io.Reader, stdout, stderr io.Writer) error {
	fs := flag.NewFlagSet("warp scan", flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	count := fs.Int("n", 256, "")
	timeout := fs.Duration("timeout", 2*time.Second, "")
	all := fs.Bool("all", false, "")
	set := fs.Bool("set", false, "")
	if err := cli.Parse(fs, args, 1, 2, "the link"); err != nil {
		return err
	}
	if *count < 0 {
		return cli.Bad("-n: want 0 or more")
	}
	profile, err := loadProfile(fs.Arg(0), stdin)
	if err != nil {
		return err
	}
	// The chain that reaches WARP over WireGuard: a link for one device
	// has one for each tunnel, in the order it tries them.
	at := -1
	for i, c := range profile.Chains {
		if c.Exit.Type == exit.WarpWGName {
			at = i
			break
		}
	}
	if at < 0 {
		for _, c := range profile.Chains {
			if c.Exit.Type == exit.WarpMASQUEName {
				return errors.New("the link reaches WARP over MASQUE only; this scan finds WireGuard endpoints, and one for MASQUE is not there yet")
			}
		}
		return fmt.Errorf("the link exits through %s, not WARP; make one with novra warp register", profile.Chains[0].Exit.Type)
	}
	c := profile.Chains[at]
	if len(c.Via) > 0 || c.Carrier.Type != carrier.DirectName {
		return errors.New("this link reaches WARP through a tunnel: the endpoint is reached from the far end of it, so there is nothing to find from here")
	}
	var device struct {
		PrivateKey    string `json:"private_key"`
		PeerPublicKey string `json:"peer_public_key"`
		Reserved      []int  `json:"reserved"`
		Device        *struct {
			ID    string `json:"id"`
			Token string `json:"token"`
			API   string `json:"api"`
		} `json:"device"`
	}
	if err := json.Unmarshal(c.Exit.Options, &device); err != nil {
		return err
	}
	prober := &warp.Prober{}
	if prober.PrivateKey, err = base64.StdEncoding.DecodeString(device.PrivateKey); err != nil {
		return fmt.Errorf("the link's private key: %v", err)
	}
	if prober.PeerPublicKey, err = base64.StdEncoding.DecodeString(device.PeerPublicKey); err != nil {
		return fmt.Errorf("the link's peer key: %v", err)
	}
	for i := 0; i < len(device.Reserved) && i < len(prober.Reserved); i++ {
		prober.Reserved[i] = byte(device.Reserved[i])
	}
	// Endpoints answer the handshake of a key they know, and a device
	// that was last used over MASQUE has its MASQUE key there: it is
	// brought back first, as the WireGuard exit would.
	if d := device.Device; d != nil && d.ID != "" && d.Token != "" {
		if err := scanOnWireGuard(ctx, &warp.Client{BaseURL: d.API}, d.ID, d.Token, prober.PrivateKey, stderr); err != nil {
			fmt.Fprintf(stderr, "%v; if the device is on MASQUE, no endpoint will answer\n", err)
		}
	}

	candidates := warp.Candidates(*count)
	if fs.NArg() == 2 {
		raw, err := readInput(fs.Arg(1), stdin)
		if err != nil {
			return err
		}
		if candidates, err = warp.ParseEndpoints(bytes.NewReader(raw), warp.EndpointPorts); err != nil {
			return err
		}
	}
	if len(candidates) == 0 {
		return errors.New("no endpoints to probe")
	}
	fmt.Fprintf(stderr, "probing %d WARP endpoints\n", len(candidates))

	var best *warp.ScanResult
	answered := 0
	warp.Scan(ctx, candidates, prober, *timeout, func(r warp.ScanResult) {
		switch {
		case r.Err == nil:
			answered++
			if best == nil || r.RTT < best.RTT {
				best = &r
			}
			fmt.Fprintf(stdout, "ok    %-22s %5dms\n", r.Endpoint, r.RTT.Milliseconds())
		case *all:
			fmt.Fprintf(stdout, "fail  %-22s %v\n", r.Endpoint, r.Err)
		}
	})
	if ctx.Err() != nil {
		return ctx.Err()
	}
	fmt.Fprintf(stderr, "%d of %d endpoints answered the handshake\n", answered, len(candidates))
	if !*set {
		return nil
	}
	if best == nil {
		return errors.New("no endpoint answered; the link is unchanged")
	}

	// The link again, with the fastest endpoint.
	fields := map[string]json.RawMessage{}
	if err := json.Unmarshal(c.Exit.Options, &fields); err != nil {
		return err
	}
	if fields["endpoint"], err = json.Marshal(best.Endpoint.String()); err != nil {
		return err
	}
	options, err := json.Marshal(fields)
	if err != nil {
		return err
	}
	profile.Chains[at].Exit = config.Stage{Type: c.Exit.Type, Options: options}
	link, err := config.EncodeLink(profile)
	if err != nil {
		return err
	}
	_, err = fmt.Fprintln(stdout, link)
	return err
}

// scanCallTimeout bounds what a scan asks of the API before it starts.
const scanCallTimeout = 20 * time.Second

// scanOnWireGuard asks the API which tunnel a device is on and, if that is
// MASQUE, has its WireGuard key enrolled again.
func scanOnWireGuard(ctx context.Context, api *warp.Client, id, token string, private []byte, stderr io.Writer) error {
	ctx, cancel := context.WithTimeout(ctx, scanCallTimeout)
	defer cancel()
	onMASQUE, err := api.OnMASQUE(ctx, id, token)
	if err != nil || !onMASQUE {
		return err
	}
	public, err := (&warp.Device{PrivateKey: private}).PublicKey()
	if err != nil {
		return err
	}
	fmt.Fprintln(stderr, "the device is on MASQUE; moving it to WireGuard for the scan (the MASQUE exit moves it back when it is used)")
	return api.EnrollWireGuard(ctx, id, token, public)
}

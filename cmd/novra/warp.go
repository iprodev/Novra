// SPDX-License-Identifier: AGPL-3.0-or-later

package main

import (
	"bytes"
	"context"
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

// warpRegister registers a device and prints a link that exits through it.
func warpRegister(ctx context.Context, args []string, stdin io.Reader, stdout, stderr io.Writer) error {
	fs := flag.NewFlagSet("warp register", flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	over := fs.String("over", "", "")
	endpoint := fs.String("endpoint", "", "")
	api := fs.String("api", warp.DefaultAPI, "")
	overMASQUE := fs.Bool("masque", false, "")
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
		if len(id) > 64 {
			id = id[:64]
		}
	}

	fmt.Fprintln(stderr, "registering a new WARP device; this accepts Cloudflare's terms of service for WARP")
	device, err := client.Register(ctx)
	if err != nil {
		return err
	}

	// What the exit needs to know of the device: for WireGuard what the
	// registration gave, for MASQUE what enrolling a second key gives.
	stage, peer, inside := exit.WarpWGName, device.Endpoint, device.Addresses
	options := map[string]any{
		"private_key":     base64.StdEncoding.EncodeToString(device.PrivateKey),
		"peer_public_key": base64.StdEncoding.EncodeToString(device.PeerPublicKey),
		"reserved":        []int{int(device.Reserved[0]), int(device.Reserved[1]), int(device.Reserved[2])},
	}
	if *overMASQUE {
		m, err := client.EnrollMASQUE(ctx, device.ID, device.Token, nil)
		if err != nil {
			return err
		}
		stage, peer, inside = exit.WarpMASQUEName, m.Endpoint, m.Addresses
		options = map[string]any{"private_key": base64.StdEncoding.EncodeToString(m.PrivateKey)}
		if m.EndpointPin != nil {
			options["pins"] = []string{hex.EncodeToString(m.EndpointPin)}
		}
		id, name = strings.Replace(id, "warp", "warp-masque", 1), strings.Replace(name, "WARP", "WARP (MASQUE)", 1)
		if len(id) > 64 {
			id = id[:64]
		}
		fmt.Fprintln(stderr, "the MASQUE exit is new: it has been tested against stand-ins, not yet against Cloudflare; if it does not connect, connect -v says why")
	}
	options["endpoint"] = peer.String()
	if *endpoint != "" {
		options["endpoint"] = *endpoint
	}
	addresses := make([]string, len(inside))
	for i, a := range inside {
		addresses[i] = a.String()
	}
	options["addresses"] = addresses
	raw, err := json.Marshal(options)
	if err != nil {
		return err
	}
	below.Exit = config.Stage{Type: stage, Options: raw}
	profile := config.Profile{Schema: config.SchemaVersion, ID: id, Name: name, Chains: []config.Chain{below}}
	if err := profile.Validate(); err != nil {
		return err
	}
	link, err := config.EncodeLink(profile)
	if err != nil {
		return err
	}
	fmt.Fprintln(stderr, "the link below holds this device's private key: it is yours alone, do not share it")
	_, err = fmt.Fprintln(stdout, link)
	return err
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
	c := profile.Chains[0]
	if c.Exit.Type == exit.WarpMASQUEName {
		return errors.New("the link reaches WARP over MASQUE; this scan finds WireGuard endpoints, and one for MASQUE is not there yet")
	}
	if c.Exit.Type != exit.WarpWGName {
		return fmt.Errorf("the link exits through %s, not WARP; make one with novra warp register", c.Exit.Type)
	}
	if len(c.Via) > 0 || c.Carrier.Type != carrier.DirectName {
		return errors.New("this link reaches WARP through a tunnel: the endpoint is reached from the far end of it, so there is nothing to find from here")
	}
	var device struct {
		PrivateKey    string `json:"private_key"`
		PeerPublicKey string `json:"peer_public_key"`
		Reserved      []int  `json:"reserved"`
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

	candidates := warp.Candidates(*count)
	if fs.NArg() == 2 {
		raw, err := readInput(fs.Arg(1), stdin)
		if err != nil {
			return err
		}
		if candidates, err = warp.ParseEndpoints(bytes.NewReader(raw)); err != nil {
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
	profile.Chains[0].Exit = config.Stage{Type: c.Exit.Type, Options: options}
	link, err := config.EncodeLink(profile)
	if err != nil {
		return err
	}
	_, err = fmt.Fprintln(stdout, link)
	return err
}

// SPDX-License-Identifier: AGPL-3.0-or-later

package main

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"log/slog"
	"net"

	"github.com/iprodev/novra/internal/carrier"
	"github.com/iprodev/novra/internal/config"
	"github.com/iprodev/novra/internal/exit"
	"github.com/iprodev/novra/internal/transport"
	"github.com/iprodev/novra/internal/warp"
)

// warpCmd handles "novra warp".
func warpCmd(ctx context.Context, args []string, stdin io.Reader, stdout, stderr io.Writer) error {
	if len(args) == 0 || args[0] != "register" {
		return errUsage
	}
	fs := flag.NewFlagSet("warp register", flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	over := fs.String("over", "", "")
	endpoint := fs.String("endpoint", "", "")
	api := fs.String("api", warp.DefaultAPI, "")
	if err := fs.Parse(args[1:]); err != nil || fs.NArg() != 0 {
		return errUsage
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

	peer := device.Endpoint.String()
	if *endpoint != "" {
		peer = *endpoint
	}
	addresses := make([]string, len(device.Addresses))
	for i, a := range device.Addresses {
		addresses[i] = a.String()
	}
	options, err := json.Marshal(map[string]any{
		"private_key":     base64.StdEncoding.EncodeToString(device.PrivateKey),
		"peer_public_key": base64.StdEncoding.EncodeToString(device.PeerPublicKey),
		"endpoint":        peer,
		"addresses":       addresses,
		"reserved":        []int{int(device.Reserved[0]), int(device.Reserved[1]), int(device.Reserved[2])},
	})
	if err != nil {
		return err
	}
	below.Exit = config.Stage{Type: exit.WarpWGName, Options: options}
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

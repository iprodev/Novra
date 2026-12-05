// SPDX-License-Identifier: AGPL-3.0-or-later

// Command novra is the Novra command-line client.
package main

import (
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"log/slog"
	"net"
	"net/netip"
	"os"
	"os/signal"
	"strings"
	"syscall"
	"time"

	"github.com/iprodev/novra/internal/builtin"
	"github.com/iprodev/novra/internal/chain"
	"github.com/iprodev/novra/internal/config"
	"github.com/iprodev/novra/internal/socks5"
	"github.com/iprodev/novra/internal/transport"
	"github.com/iprodev/novra/internal/version"
)

const usage = `usage:
  novra version                     print build information
  novra connect [-listen ADDR] [-v] <link|file|->
                                    connect with a profile and serve SOCKS5
                                    on ADDR (default 127.0.0.1:1080)
  novra scan (-link LINK | -zone ZONE [-protocol novra|dnstt])
             [-c 64] [-timeout 4s] [-fingerprint NAME] [-stealth]
             [-record txt|aaaa] [-all] [-top N] <file|->
                                    find resolvers that carry the tunnel; the
                                    file lists resolvers and CIDR ranges.
                                    With -link and -top N, print the link
                                    with the N fastest of them.
  novra link decode <link>          print the profile inside a novra:// link
  novra link encode <file|->        print the novra:// link for a profile JSON file

resolvers:
  192.0.2.1  192.0.2.1:5353         DNS over UDP
  tcp://192.0.2.1                   DNS over TCP
  tls://192.0.2.1                   DNS over TLS
  tls://dns.example#192.0.2.1       the same, with a certificate for a name
  https://192.0.2.1/dns-query       DNS over HTTPS
  https://dns.example/dns-query#192.0.2.1

TLS and HTTPS resolvers see the handshake of a browser: chrome unless the
profile or -fingerprint says firefox, safari, or go for Go's own.
`

// buildTimeout bounds connecting one chain.
const buildTimeout = 60 * time.Second

// errUsage marks errors caused by wrong arguments; they exit with status 2.
var errUsage = errors.New("usage")

func main() {
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	os.Exit(run(ctx, os.Args[1:], os.Stdin, os.Stdout, os.Stderr))
}

// run executes the command line and returns the process exit status.
func run(ctx context.Context, args []string, stdin io.Reader, stdout, stderr io.Writer) int {
	err := dispatch(ctx, args, stdin, stdout, stderr)
	switch {
	case err == nil:
		return 0
	case errors.Is(err, errUsage):
		fmt.Fprint(stderr, usage)
		return 2
	default:
		fmt.Fprintln(stderr, "novra:", err)
		return 1
	}
}

func dispatch(ctx context.Context, args []string, stdin io.Reader, stdout, stderr io.Writer) error {
	if len(args) == 0 {
		return errUsage
	}
	switch args[0] {
	case "version":
		_, err := fmt.Fprintln(stdout, version.String("novra"))
		return err
	case "connect":
		return connect(ctx, args[1:], stdin, stderr)
	case "scan":
		return scanCmd(ctx, args[1:], stdin, stdout, stderr)
	case "link":
		return link(args[1:], stdin, stdout)
	case "help", "-h", "--help":
		_, err := fmt.Fprint(stdout, usage)
		return err
	default:
		return errUsage
	}
}

func connect(ctx context.Context, args []string, stdin io.Reader, stderr io.Writer) error {
	fs := flag.NewFlagSet("connect", flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	listen := fs.String("listen", "127.0.0.1:1080", "")
	verbose := fs.Bool("v", false, "")
	if err := fs.Parse(args); err != nil || fs.NArg() != 1 {
		return errUsage
	}
	if err := requireLoopback(*listen); err != nil {
		return err
	}
	p, err := loadProfile(fs.Arg(0), stdin)
	if err != nil {
		return err
	}

	level := slog.LevelInfo
	if *verbose {
		level = slog.LevelDebug
	}
	log := slog.New(slog.NewTextHandler(stderr, &slog.HandlerOptions{Level: level}))

	ch, err := buildFirst(ctx, p, log)
	if err != nil {
		return err
	}
	defer ch.Close()
	dialer, err := ch.Dialer()
	if err != nil {
		return err
	}

	ln, err := net.Listen("tcp", *listen)
	if err != nil {
		return err
	}
	log.Info("connected", "profile", p.Name, "chain", ch.String(), "socks5", ln.Addr().String())
	return (&socks5.Server{Dialer: dialer, Logger: log.With("component", "socks5")}).Serve(ctx, ln)
}

// buildFirst connects the profile's chains in order of preference and
// returns the first that works.
func buildFirst(ctx context.Context, p config.Profile, log *slog.Logger) (*chain.Chain, error) {
	reg := builtin.Registry()
	env := transport.Env{Logger: log}
	var errs []error
	for i, c := range p.Chains {
		bctx, cancel := context.WithTimeout(ctx, buildTimeout)
		ch, err := chain.Build(bctx, reg, env, c)
		cancel()
		if err == nil {
			return ch, nil
		}
		if ctx.Err() != nil {
			return nil, ctx.Err()
		}
		log.Warn("chain failed", "chain", i, "err", err)
		errs = append(errs, fmt.Errorf("chain %d: %w", i, err))
	}
	return nil, fmt.Errorf("no chain could connect: %w", errors.Join(errs...))
}

// requireLoopback refuses listen addresses outside this device: the SOCKS5
// server has no authentication yet.
func requireLoopback(listen string) error {
	host, _, err := net.SplitHostPort(listen)
	if err != nil {
		return fmt.Errorf("%w: -listen: %v", errUsage, err)
	}
	if host == "localhost" {
		return nil
	}
	if ip, err := netip.ParseAddr(host); err == nil && ip.IsLoopback() {
		return nil
	}
	return fmt.Errorf("-listen %s: only loopback addresses are allowed until SOCKS5 authentication exists", listen)
}

// loadProfile reads a novra:// link, a profile JSON file, or JSON on stdin.
func loadProfile(arg string, stdin io.Reader) (config.Profile, error) {
	if strings.HasPrefix(strings.ToLower(strings.TrimSpace(arg)), config.LinkScheme) {
		return config.DecodeLink(arg)
	}
	raw, err := readInput(arg, stdin)
	if err != nil {
		return config.Profile{}, err
	}
	var p config.Profile
	if err := json.Unmarshal(raw, &p); err != nil {
		return config.Profile{}, fmt.Errorf("read profile: %w", err)
	}
	return p, p.Validate()
}

func link(args []string, stdin io.Reader, stdout io.Writer) error {
	if len(args) != 2 {
		return errUsage
	}
	switch args[0] {
	case "decode":
		p, err := config.DecodeLink(args[1])
		if err != nil {
			return err
		}
		enc := json.NewEncoder(stdout)
		enc.SetIndent("", "  ")
		return enc.Encode(p)

	case "encode":
		raw, err := readInput(args[1], stdin)
		if err != nil {
			return err
		}
		var p config.Profile
		if err := json.Unmarshal(raw, &p); err != nil {
			return fmt.Errorf("read profile: %w", err)
		}
		l, err := config.EncodeLink(p)
		if err != nil {
			return err
		}
		_, err = fmt.Fprintln(stdout, l)
		return err

	default:
		return errUsage
	}
}

// readInput reads a file, or stdin when path is "-".
func readInput(path string, stdin io.Reader) ([]byte, error) {
	if path == "-" {
		return io.ReadAll(stdin)
	}
	return os.ReadFile(path)
}

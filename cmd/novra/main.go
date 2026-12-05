// SPDX-License-Identifier: AGPL-3.0-or-later

// Command novra is the Novra command-line client.
//
// In milestone M0 it handles share links; connecting arrives with the
// engine in later milestones (see docs/ARCHITECTURE.md, section 19).
package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"

	"github.com/iprodev/novra/internal/config"
	"github.com/iprodev/novra/internal/version"
)

const usage = `usage:
  novra version                 print build information
  novra link decode <link>      print the profile inside a novra:// link
  novra link encode <file|->    print the novra:// link for a profile JSON file
`

// errUsage marks errors caused by wrong arguments; they exit with status 2.
var errUsage = errors.New("usage")

func main() {
	os.Exit(run(os.Args[1:], os.Stdin, os.Stdout, os.Stderr))
}

// run executes the command line and returns the process exit status.
func run(args []string, stdin io.Reader, stdout, stderr io.Writer) int {
	err := dispatch(args, stdin, stdout)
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

func dispatch(args []string, stdin io.Reader, stdout io.Writer) error {
	if len(args) == 0 {
		return errUsage
	}
	switch args[0] {
	case "version":
		_, err := fmt.Fprintln(stdout, version.String("novra"))
		return err
	case "link":
		return link(args[1:], stdin, stdout)
	case "help", "-h", "--help":
		_, err := fmt.Fprint(stdout, usage)
		return err
	default:
		return errUsage
	}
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

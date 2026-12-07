// SPDX-License-Identifier: AGPL-3.0-or-later

package config

import (
	"bytes"
	"encoding/json"
	"fmt"
	"net"
	"net/netip"
	"strconv"

	"github.com/iprodev/novra/internal/router"
)

// SettingsVersion is the settings schema this build reads and writes.
const SettingsVersion = 1

// Settings is what the engine runs with besides the profile it connects:
// where it listens for applications, and how it watches the connection.
// They are the same whichever profile is connected.
type Settings struct {
	Schema int `json:"schema"`
	// SOCKS5 is the proxy applications reach the tunnel through.
	SOCKS5 SOCKS5Settings `json:"socks5"`
	// ConnectOnStart is the ID of the profile the service connects when
	// it starts, and keeps trying to; empty for none.
	ConnectOnStart string `json:"connect_on_start,omitempty"`
	// Health is how a connection is told from a tunnel that is up and
	// carries nothing.
	Health HealthSettings `json:"health"`
	// Reconnect is what happens when a connection is lost.
	Reconnect ReconnectSettings `json:"reconnect"`
	// Routing says which destinations go through the tunnel, which are
	// reached directly and which are refused. Empty, everything goes
	// through the tunnel.
	Routing router.Config `json:"routing"`
}

// SOCKS5Settings configure the SOCKS5 proxy.
type SOCKS5Settings struct {
	// Listen is the address the proxy listens on, 127.0.0.1:1080 unless
	// said otherwise; "off" for no proxy. An address other devices can
	// reach needs a username and password.
	Listen   string `json:"listen"`
	Username string `json:"username,omitempty"`
	Password string `json:"password,omitempty"`
}

// HealthSettings configure the check that a chain carries traffic to the
// internet: a stream opened through it to one of Targets.
type HealthSettings struct {
	// Targets are tried in order until a stream to one opens. With none,
	// a chain that could be built counts as connected, and nothing
	// watches it afterwards.
	Targets []string `json:"targets"`
	// IntervalS is how long the tunnel may go without a stream opening
	// through it before the check is made again, in seconds.
	IntervalS int `json:"interval_s"`
}

// ReconnectSettings configure reconnecting.
type ReconnectSettings struct {
	// GiveUpAfterS is how long a lost connection is tried again for, in
	// seconds; 0 means for as long as it takes.
	GiveUpAfterS int `json:"give_up_after_s"`
}

// SOCKS5Off is the listen address that turns the SOCKS5 proxy off.
const SOCKS5Off = "off"

// DefaultSettings returns the settings of a fresh installation.
func DefaultSettings() Settings {
	return Settings{
		Schema: SettingsVersion,
		SOCKS5: SOCKS5Settings{Listen: "127.0.0.1:1080"},
		Health: HealthSettings{
			// Two addresses that answer on port 443 from anywhere and
			// are unlikely to go away. Nothing is sent to them: the
			// connection is closed as soon as it is open.
			Targets:   []string{"1.1.1.1:443", "8.8.8.8:443"},
			IntervalS: 60,
		},
	}
}

// settingsError is ErrInvalid in the words that fit settings.
type settingsError struct{ what string }

func (e *settingsError) Error() string        { return "invalid settings: " + e.what }
func (e *settingsError) Is(target error) bool { return target == ErrInvalid }

// InvalidSettings returns the error for settings that cannot be used. It
// is ErrInvalid to errors.Is.
func InvalidSettings(format string, args ...any) error {
	return &settingsError{what: fmt.Sprintf(format, args...)}
}

// DecodeSettings reads settings, refusing fields this build does not know,
// and validates them.
func DecodeSettings(raw []byte) (Settings, error) {
	s := DefaultSettings()
	dec := json.NewDecoder(bytes.NewReader(raw))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&s); err != nil {
		return Settings{}, InvalidSettings("%v", err)
	}
	return s, s.Validate()
}

// Validate checks the settings.
func (s *Settings) Validate() error {
	bad := InvalidSettings
	if s.Schema != SettingsVersion {
		return bad("schema %d, this build supports %d", s.Schema, SettingsVersion)
	}
	if s.SOCKS5.Listen != SOCKS5Off {
		host, _, err := splitHostPort(s.SOCKS5.Listen)
		if err != nil {
			return bad("socks5.listen: %v", err)
		}
		if (s.SOCKS5.Username == "") != (s.SOCKS5.Password == "") {
			return bad("socks5: a username and a password go together")
		}
		if len(s.SOCKS5.Username) > 255 || len(s.SOCKS5.Password) > 255 {
			return bad("socks5: a username and a password have at most 255 bytes")
		}
		if s.SOCKS5.Username == "" && !loopback(host) {
			return bad("socks5.listen %s: an address other devices can reach needs a username and a password", s.SOCKS5.Listen)
		}
	}
	if s.ConnectOnStart != "" && !idPattern.MatchString(s.ConnectOnStart) {
		return bad("connect_on_start: %q is not a profile ID", s.ConnectOnStart)
	}
	for _, target := range s.Health.Targets {
		if host, _, err := splitHostPort(target); err != nil || host == "" {
			return bad("health.targets: %q: want host:port", target)
		}
	}
	if s.Health.IntervalS < 5 || s.Health.IntervalS > 3600 {
		return bad("health.interval_s: want 5 to 3600 seconds")
	}
	if s.Reconnect.GiveUpAfterS < 0 {
		return bad("reconnect.give_up_after_s: want 0 or more")
	}
	if err := s.Routing.Validate(); err != nil {
		return bad("routing.%v", err)
	}
	return nil
}

// splitHostPort splits "host:port" and checks the port.
func splitHostPort(s string) (host string, port uint16, err error) {
	host, text, err := net.SplitHostPort(s)
	if err != nil {
		return "", 0, err
	}
	n, err := strconv.ParseUint(text, 10, 16)
	if err != nil {
		return "", 0, fmt.Errorf("port %q", text)
	}
	return host, uint16(n), nil
}

// loopback reports whether host is this device and nothing else.
func loopback(host string) bool {
	if host == "localhost" {
		return true
	}
	ip, err := netip.ParseAddr(host)
	return err == nil && ip.IsLoopback()
}

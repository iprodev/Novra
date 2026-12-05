// SPDX-License-Identifier: AGPL-3.0-or-later

// Package warp registers devices with Cloudflare WARP.
//
// The registration API is not published. What is here is what the WARP
// clients are known to send and receive; docs/protocols/warp.md has the
// details and what could not be verified.
package warp

import (
	"bytes"
	"context"
	"crypto/ecdh"
	"crypto/rand"
	"crypto/tls"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/netip"
	"strings"
	"time"
)

const (
	// DefaultAPI is where Cloudflare serves the registration API.
	DefaultAPI = "https://api.cloudflareclient.com"
	// apiVersion is the API version in the path, and clientVersion and
	// userAgent the client the requests say they come from.
	apiVersion    = "v0a4471"
	clientVersion = "a-6.35-4471"
	userAgent     = "WARP for Android"
	// DefaultPort is the UDP port WARP's WireGuard endpoints listen on;
	// the API gives their addresses with port 0.
	DefaultPort = 2408
	// maxResponse bounds what is read of a response.
	maxResponse = 1 << 20
	keySize     = 32
)

// Device is a registered device: what a WireGuard tunnel to WARP needs.
type Device struct {
	// ID and Token identify the device to the API.
	ID    string
	Token string
	// PrivateKey is the device's WireGuard key; PeerPublicKey is WARP's.
	PrivateKey    []byte
	PeerPublicKey []byte
	// Endpoint is where WARP's WireGuard endpoint is, by address.
	Endpoint netip.AddrPort
	// Addresses are the device's addresses inside the tunnel.
	Addresses []netip.Addr
	// Reserved are the bytes that go in the reserved field of every
	// WireGuard message.
	Reserved [3]byte
}

// Client talks to the registration API.
type Client struct {
	// BaseURL is the API's address; empty means DefaultAPI.
	BaseURL string
	// Dial, if set, makes the connections to the API, for example
	// through a tunnel when the API cannot be reached directly.
	Dial func(ctx context.Context, network, addr string) (net.Conn, error)
}

// ErrAPI is wrapped by every error the API itself reported.
var ErrAPI = errors.New("warp: the API refused")

func (c *Client) http() *http.Client {
	return &http.Client{
		Timeout: 2 * time.Minute, // generous: the path may be a slow tunnel
		Transport: &http.Transport{
			DialContext: c.Dial,
			// The API is known to turn away TLS handshakes unlike its
			// own client's; TLS 1.2 is what has kept working for
			// third-party clients.
			TLSClientConfig: &tls.Config{MinVersion: tls.VersionTLS12, MaxVersion: tls.VersionTLS12},
		},
	}
}

// registration is the body of a registration request.
type registration struct {
	Key          string `json:"key"`
	InstallID    string `json:"install_id"`
	FCMToken     string `json:"fcm_token"`
	TOS          string `json:"tos"`
	Model        string `json:"model"`
	SerialNumber string `json:"serial_number"`
	OSVersion    string `json:"os_version"`
	KeyType      string `json:"key_type"`
	TunnelType   string `json:"tunnel_type"`
	Locale       string `json:"locale"`
}

// account is what the API answers a registration with, as far as it is
// used.
type account struct {
	ID     string `json:"id"`
	Token  string `json:"token"`
	Config struct {
		ClientID string `json:"client_id"`
		Peers    []struct {
			PublicKey string `json:"public_key"`
			Endpoint  struct {
				V4 string `json:"v4"`
				V6 string `json:"v6"`
			} `json:"endpoint"`
		} `json:"peers"`
		Interface struct {
			Addresses struct {
				V4 string `json:"v4"`
				V6 string `json:"v6"`
			} `json:"addresses"`
		} `json:"interface"`
	} `json:"config"`
}

// Register creates a new device with a fresh key and turns WARP on for it.
// Registering accepts Cloudflare's terms of service for WARP on behalf of
// whoever runs it.
func (c *Client) Register(ctx context.Context) (*Device, error) {
	key, err := ecdh.X25519().GenerateKey(rand.Reader)
	if err != nil {
		return nil, err
	}
	serial := make([]byte, 8)
	if _, err := rand.Read(serial); err != nil {
		return nil, err
	}
	var acc account
	err = c.call(ctx, http.MethodPost, "/reg", "", registration{
		Key:          base64.StdEncoding.EncodeToString(key.PublicKey().Bytes()),
		TOS:          time.Now().UTC().Format("2006-01-02T15:04:05.000Z"),
		Model:        "PC",
		SerialNumber: hex.EncodeToString(serial),
		KeyType:      "curve25519",
		TunnelType:   "wireguard",
		Locale:       "en_US",
	}, &acc)
	if err != nil {
		return nil, err
	}
	d, err := acc.device(key.Bytes())
	if err != nil {
		return nil, err
	}
	enable := map[string]bool{"warp_enabled": true}
	if err := c.call(ctx, http.MethodPatch, "/reg/"+d.ID, d.Token, enable, nil); err != nil {
		return nil, fmt.Errorf("turning WARP on for the new device: %w", err)
	}
	return d, nil
}

// device checks the API's answer and takes from it what a tunnel needs.
func (a *account) device(private []byte) (*Device, error) {
	bad := func(what string) error {
		return fmt.Errorf("warp: the API's answer has no usable %s", what)
	}
	if a.ID == "" || a.Token == "" {
		return nil, bad("device ID and token")
	}
	if len(a.Config.Peers) == 0 {
		return nil, bad("peer")
	}
	peer := a.Config.Peers[0]
	public, err := base64.StdEncoding.DecodeString(peer.PublicKey)
	if err != nil || len(public) != keySize {
		return nil, bad("peer key")
	}
	endpoint, err := netip.ParseAddrPort(peer.Endpoint.V4)
	if err != nil {
		return nil, bad("endpoint")
	}
	if endpoint.Port() == 0 {
		endpoint = netip.AddrPortFrom(endpoint.Addr(), DefaultPort)
	}
	d := &Device{ID: a.ID, Token: a.Token, PrivateKey: private, PeerPublicKey: public, Endpoint: endpoint}
	for _, s := range []string{a.Config.Interface.Addresses.V4, a.Config.Interface.Addresses.V6} {
		if s == "" {
			continue
		}
		ip, err := netip.ParseAddr(s)
		if err != nil {
			return nil, bad("tunnel address")
		}
		d.Addresses = append(d.Addresses, ip)
	}
	if len(d.Addresses) == 0 {
		return nil, bad("tunnel address")
	}
	// The client ID is three bytes; they are the reserved bytes.
	if a.Config.ClientID != "" {
		id, err := base64.StdEncoding.DecodeString(a.Config.ClientID)
		if err != nil || len(id) != len(d.Reserved) {
			return nil, bad("client ID")
		}
		copy(d.Reserved[:], id)
	}
	return d, nil
}

// call makes one API request with a JSON body and decodes the JSON answer
// into out, if out is not nil.
func (c *Client) call(ctx context.Context, method, path, token string, body, out any) error {
	base := c.BaseURL
	if base == "" {
		base = DefaultAPI
	}
	payload, err := json.Marshal(body)
	if err != nil {
		return err
	}
	req, err := http.NewRequestWithContext(ctx, method, strings.TrimSuffix(base, "/")+"/"+apiVersion+path, bytes.NewReader(payload))
	if err != nil {
		return err
	}
	req.Header.Set("User-Agent", userAgent)
	req.Header.Set("CF-Client-Version", clientVersion)
	req.Header.Set("Content-Type", "application/json; charset=UTF-8")
	req.Header.Set("Accept", "application/json")
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	resp, err := c.http().Do(req)
	if err != nil {
		return fmt.Errorf("warp: reaching the API: %w", err)
	}
	defer resp.Body.Close()
	answer, err := io.ReadAll(io.LimitReader(resp.Body, maxResponse))
	if err != nil {
		return fmt.Errorf("warp: reading the API's answer: %w", err)
	}
	if resp.StatusCode < 200 || resp.StatusCode > 299 {
		return fmt.Errorf("%w: HTTP %d: %s", ErrAPI, resp.StatusCode, apiMessage(answer))
	}
	if out == nil {
		return nil
	}
	if err := json.Unmarshal(answer, out); err != nil {
		return fmt.Errorf("warp: the API's answer is not what was expected: %w", err)
	}
	return nil
}

// apiMessage returns the first error message in an API answer, or the
// start of the answer if it holds none.
func apiMessage(answer []byte) string {
	var e struct {
		Errors []struct {
			Code    int    `json:"code"`
			Message string `json:"message"`
		} `json:"errors"`
	}
	if json.Unmarshal(answer, &e) == nil && len(e.Errors) > 0 {
		return fmt.Sprintf("%s (code %d)", e.Errors[0].Message, e.Errors[0].Code)
	}
	text := strings.TrimSpace(string(answer))
	if len(text) > 200 {
		text = text[:200] + "…"
	}
	return text
}

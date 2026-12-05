// SPDX-License-Identifier: AGPL-3.0-or-later

package config

import (
	"bytes"
	"compress/flate"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"strings"
)

// LinkScheme prefixes every share link.
const LinkScheme = "novra://"

// MaxLinkProfileSize caps the decompressed size of a profile read from a
// link, so a hostile link cannot exhaust memory.
const MaxLinkProfileSize = 64 << 10

// ErrBadLink is wrapped by every error DecodeLink returns.
var ErrBadLink = errors.New("config: invalid share link")

// EncodeLink validates p and returns its share link: the scheme followed by
// unpadded base64url of the DEFLATE-compressed profile JSON.
func EncodeLink(p Profile) (string, error) {
	if err := p.Validate(); err != nil {
		return "", err
	}
	raw, err := json.Marshal(p)
	if err != nil {
		return "", fmt.Errorf("config: encode profile: %w", err)
	}

	var buf bytes.Buffer
	w, err := flate.NewWriter(&buf, flate.BestCompression)
	if err != nil {
		return "", err
	}
	if _, err := w.Write(raw); err != nil {
		return "", err
	}
	if err := w.Close(); err != nil {
		return "", err
	}
	return LinkScheme + base64.RawURLEncoding.EncodeToString(buf.Bytes()), nil
}

// DecodeLink parses and validates a share link. Surrounding whitespace is
// ignored and the scheme is matched case-insensitively.
func DecodeLink(link string) (Profile, error) {
	link = strings.TrimSpace(link)
	if len(link) < len(LinkScheme) || !strings.EqualFold(link[:len(LinkScheme)], LinkScheme) {
		return Profile{}, fmt.Errorf("%w: missing %s prefix", ErrBadLink, LinkScheme)
	}

	compressed, err := base64.RawURLEncoding.DecodeString(link[len(LinkScheme):])
	if err != nil {
		return Profile{}, fmt.Errorf("%w: %v", ErrBadLink, err)
	}

	r := flate.NewReader(bytes.NewReader(compressed))
	defer r.Close()
	raw, err := io.ReadAll(io.LimitReader(r, MaxLinkProfileSize+1))
	if err != nil {
		return Profile{}, fmt.Errorf("%w: %v", ErrBadLink, err)
	}
	if len(raw) > MaxLinkProfileSize {
		return Profile{}, fmt.Errorf("%w: profile larger than %d bytes", ErrBadLink, MaxLinkProfileSize)
	}

	var p Profile
	dec := json.NewDecoder(bytes.NewReader(raw))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&p); err != nil {
		return Profile{}, fmt.Errorf("%w: %v", ErrBadLink, err)
	}
	if err := p.Validate(); err != nil {
		return Profile{}, fmt.Errorf("%w: %w", ErrBadLink, err)
	}
	return p, nil
}

// SPDX-License-Identifier: AGPL-3.0-or-later

package main

import (
	"bytes"
	"context"
	"strings"
	"testing"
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
		{[]string{"connect", "novra://not-a-link"}, "", 1},
	}
	for _, tt := range tests {
		if status, _, _ := execute(tt.stdin, tt.args...); status != tt.status {
			t.Errorf("novra %v: status %d, want %d", tt.args, status, tt.status)
		}
	}
}

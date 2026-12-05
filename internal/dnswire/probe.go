// SPDX-License-Identifier: AGPL-3.0-or-later

package dnswire

// ProbeQuery returns the query a client sends when it polls the server: a
// TXT query in z carrying no packets, from a fresh random client ID. A
// resolver that returns a tunnel answer to it can carry the tunnel.
func ProbeQuery(z Zone, p Profile) ([]byte, error) {
	name, err := encodeName(p.AppendUpstream(nil, NewClientID(), nil), z)
	if err != nil {
		return nil, err
	}
	return buildQuery(name)
}

// CheckTunnelResponse reports whether resp is a tunnel answer in z: a
// successful response with a TXT answer inside the zone.
func CheckTunnelResponse(resp []byte, z Zone) error {
	_, err := parseResponse(resp, z)
	return err
}

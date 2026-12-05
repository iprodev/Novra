// SPDX-License-Identifier: AGPL-3.0-or-later

package dnswire

import (
	"sync"
	"time"
)

// deadline is a resettable read deadline for the queue-backed connections
// in this package. done returns a channel that is closed once the deadline
// has passed.
type deadline struct {
	mu     sync.Mutex
	timer  *time.Timer
	ch     chan struct{}
	closed bool
}

func newDeadline() *deadline {
	return &deadline{ch: make(chan struct{})}
}

// set arms the deadline; the zero time disarms it.
func (d *deadline) set(t time.Time) {
	d.mu.Lock()
	defer d.mu.Unlock()

	if d.timer != nil && !d.timer.Stop() {
		// The timer fired; its function closes (or has closed) the
		// channel it captured, so that channel must be replaced.
		d.closed = true
	}
	d.timer = nil
	if d.closed {
		d.ch = make(chan struct{})
		d.closed = false
	}
	if t.IsZero() {
		return
	}
	if dur := time.Until(t); dur > 0 {
		ch := d.ch
		d.timer = time.AfterFunc(dur, func() { close(ch) })
		return
	}
	close(d.ch)
	d.closed = true
}

func (d *deadline) done() <-chan struct{} {
	d.mu.Lock()
	defer d.mu.Unlock()
	return d.ch
}

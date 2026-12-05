// SPDX-License-Identifier: AGPL-3.0-or-later

package transport

import (
	"context"
	"errors"
	"io"
	"net"
	"sync"
)

// Join copies data in both directions between a and b until both
// directions finish or ctx is cancelled, then closes both connections.
//
// When one direction reaches EOF, the write side of its destination is
// closed if the connection supports half-close; otherwise the whole
// destination is closed, which also ends the other direction.
func Join(ctx context.Context, a, b net.Conn) error {
	var (
		wg   sync.WaitGroup
		once sync.Once
		err  error
	)
	record := func(e error) {
		if e != nil && !errors.Is(e, net.ErrClosed) && !errors.Is(e, io.ErrClosedPipe) {
			once.Do(func() { err = e })
		}
	}
	pump := func(dst, src net.Conn) {
		defer wg.Done()
		_, e := io.Copy(dst, src)
		record(e)
		if hc, ok := dst.(interface{ CloseWrite() error }); ok {
			record(hc.CloseWrite())
		} else {
			dst.Close()
		}
	}

	stop := context.AfterFunc(ctx, func() {
		a.Close()
		b.Close()
	})
	defer stop()

	wg.Add(2)
	go pump(a, b)
	go pump(b, a)
	wg.Wait()

	a.Close()
	b.Close()
	return err
}

// SPDX-License-Identifier: AGPL-3.0-or-later

//go:build tools

// Package tools is never built. It names what the app is built from and
// tested with, so that go.mod says at which version each is taken: Go
// keeps a module's requirements for what its packages import.
package tools

import (
	// The engine, as an app has it: gomobile binds this package for
	// Android (make android-engine).
	_ "github.com/iprodev/novracore/mobile"
	// What gomobile itself needs to be in the module.
	_ "golang.org/x/mobile/bind"

	// The two programs the emulator test runs beside the app
	// (scripts/android-e2e.sh): a real server, and the command line
	// client, with which the app's store is written. The command line
	// also goes into the packages for Linux, with the engine as the
	// system's service (scripts/linux-release.sh).
	_ "github.com/iprodev/novracore/cmd/novra"
	_ "github.com/iprodev/novracore/cmd/novrad"
	_ "github.com/iprodev/novraserver/cmd/novra-server"
)

GO        ?= go
VERSION   ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo dev)
COMMIT    ?= $(shell git rev-parse --short HEAD 2>/dev/null || echo none)
DATE      ?= $(shell date -u +%Y-%m-%dT%H:%M:%SZ)
PKG       := github.com/iprodev/novra/internal/version
LDFLAGS   := -s -w -buildid= \
             -X $(PKG).Version=$(VERSION) \
             -X $(PKG).Commit=$(COMMIT) \
             -X $(PKG).Date=$(DATE)
BUILD     := CGO_ENABLED=0 $(GO) build -trimpath -ldflags '$(LDFLAGS)'
COMMANDS  := $(notdir $(wildcard cmd/*))

# os/arch[/mips-float] targets for release binaries.
TARGETS := linux/amd64 linux/arm64 linux/arm linux/mips/softfloat linux/mipsle/softfloat \
           windows/amd64 windows/arm64 darwin/amd64 darwin/arm64 android/arm64

SPDX := // SPDX-License-Identifier: AGPL-3.0-or-later

.PHONY: all build test test-root race vet fmt fmt-check license-check header-check deps-check fuzz cross clean \
        android-engine android-check android-apk

all: fmt-check license-check vet test build

build:
	@mkdir -p bin
	$(BUILD) -o bin/ ./cmd/...

test:
	$(GO) test ./...

race:
	$(GO) test -race ./...

vet:
	$(GO) vet ./...

fmt:
	gofmt -w .

fmt-check:
	@out=$$(gofmt -l .); if [ -n "$$out" ]; then echo "gofmt needed:"; echo "$$out"; exit 1; fi

license-check: header-check deps-check

# Every Go file starts with the SPDX line.
header-check:
	@bad=$$(find . -name '*.go' -not -path './.git/*' | sort | while read -r f; do \
	  [ "$$(head -n 1 "$$f")" = "$(SPDX)" ] || echo "$$f"; done); \
	if [ -n "$$bad" ]; then echo "missing SPDX header:"; echo "$$bad"; exit 1; fi

# Every linked dependency is permissively licensed.
deps-check:
	@./scripts/check-dep-licenses.sh

FUZZTIME ?= 30s

# What needs root: the tunnel device, on a real kernel, in networks of its
# own. Run as root; without it the tests skip themselves.
test-root:
	$(GO) test -count=1 -v -run 'TestMarked|TestOpen|TestSystemTunnel' ./internal/sockmark ./internal/tundev ./internal/e2e

# The Android app. Its engine is package mobile, bound for Kotlin by
# gomobile, which needs the Android NDK (ANDROID_NDK_HOME); the app itself
# is built by Flutter (scripts/install-flutter.sh says which). The version
# of gomobile is the one go.mod names.
ANDROID_ABIS   ?= android/arm64,android/arm,android/amd64
ANDROID_APKS   ?= android-arm64,android-arm,android-x64
MOBILE_VERSION  = $(shell $(GO) list -m -f '{{.Version}}' golang.org/x/mobile)
APP_VERSION    ?= 0.0.0
APP_BUILD      ?= 1

android-engine:
	$(GO) install golang.org/x/mobile/cmd/gomobile@$(MOBILE_VERSION) golang.org/x/mobile/cmd/gobind@$(MOBILE_VERSION)
	@mkdir -p app/android/app/libs
	PATH="$$($(GO) env GOPATH)/bin:$$PATH" gomobile bind -target=$(ANDROID_ABIS) -androidapi 24 \
	  -javapkg io.github.iprodev.novra.engine -trimpath -ldflags '$(LDFLAGS)' \
	  -o app/android/app/libs/novra.aar ./mobile

android-check:
	cd app && flutter pub get && flutter analyze && flutter test

android-apk: android-engine
	cd app && flutter pub get && flutter build apk --release --split-per-abi \
	  --target-platform $(ANDROID_APKS) --build-name=$(APP_VERSION) --build-number=$(APP_BUILD)

fuzz:
	$(GO) test -run '^$$' -fuzz FuzzDecodeLink -fuzztime $(FUZZTIME) ./internal/config
	$(GO) test -run '^$$' -fuzz FuzzParse -fuzztime $(FUZZTIME) ./internal/dnswire
	$(GO) test -run '^$$' -fuzz FuzzParseResolver -fuzztime $(FUZZTIME) ./internal/carrier
	$(GO) test -run '^$$' -fuzz FuzzReadStatus -fuzztime $(FUZZTIME) ./internal/masque
	$(GO) test -run '^$$' -fuzz FuzzReadCapsules -fuzztime $(FUZZTIME) ./internal/masque
	$(GO) test -run '^$$' -fuzz FuzzName -fuzztime $(FUZZTIME) ./internal/router
	$(GO) test -run '^$$' -fuzz FuzzParseList -fuzztime $(FUZZTIME) ./internal/router
	$(GO) test -run '^$$' -fuzz FuzzExchange -fuzztime $(FUZZTIME) ./internal/tundns

cross:
	@set -e; for t in $(TARGETS); do \
	  os=$$(echo $$t | cut -d/ -f1); arch=$$(echo $$t | cut -d/ -f2); mips=$$(echo $$t | cut -d/ -f3); \
	  for c in $(COMMANDS); do \
	    ext=; [ $$os = windows ] && ext=.exe; \
	    out=dist/$$c-$$os-$$arch$$ext; \
	    echo "build $$out"; \
	    GOOS=$$os GOARCH=$$arch GOMIPS=$$mips $(BUILD) -o $$out ./cmd/$$c; \
	  done; \
	done

clean:
	rm -rf bin dist

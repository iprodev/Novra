GO        ?= go

# The app's engine is Novra's core, taken as a Go module at the version
# go.mod names. The engine knows that version without being told: the Go
# toolchain writes it into what it builds.
CORE          := github.com/iprodev/novracore
CORE_VERSION   = $(shell $(GO) list -m -f '{{.Version}}' $(CORE))
# Where the core's files are, fetched first if they are not there yet.
CORE_DIR       = $(shell $(GO) mod download $(CORE) && $(GO) list -m -f '{{.Dir}}' $(CORE))
LDFLAGS       := -s -w -buildid=

# Package mobile of the core is bound for Kotlin by gomobile, which needs
# the Android NDK (ANDROID_NDK_HOME); the app itself is built by Flutter
# (scripts/install-flutter.sh says which). The version of gomobile is the
# one go.mod names.
ANDROID_ABIS   ?= android/arm64,android/arm,android/amd64
ANDROID_APKS   ?= android-arm64,android-arm,android-x64
MOBILE_VERSION  = $(shell $(GO) list -m -f '{{.Version}}' golang.org/x/mobile)
APP_VERSION    ?= 0.0.0
APP_BUILD      ?= 1

# What the engine answers, as the core wrote it down, and the copy of it
# the app's tests read.
ANSWERS      = $(CORE_DIR)/mobile/testdata/api.json
ANSWERS_HERE = app/test/fixtures/api.json

.PHONY: all android-engine android-answers android-check android-apk android-apk-universal linux-packages clean

all: android-check

android-engine:
	$(GO) install golang.org/x/mobile/cmd/gomobile@$(MOBILE_VERSION) golang.org/x/mobile/cmd/gobind@$(MOBILE_VERSION)
	@mkdir -p app/android/app/libs
	PATH="$$($(GO) env GOPATH)/bin:$$PATH" gomobile bind -target=$(ANDROID_ABIS) -androidapi 24 \
	  -javapkg app.iprodev.novra.engine -trimpath -ldflags '$(LDFLAGS)' \
	  -o app/android/app/libs/novra.aar $(CORE)/mobile

# Takes the engine's answers from the core go.mod names: to be run when
# that version changes, before the app is made to read what changed.
android-answers:
	cp "$(ANSWERS)" $(ANSWERS_HERE)

# The app's own checks. They test the app with the engine's answers, which
# have to be the ones of the core the app is built on.
android-check:
	@cmp -s "$(ANSWERS)" $(ANSWERS_HERE) || { \
	  echo "$(ANSWERS_HERE) is not what the core $(CORE_VERSION) answers."; \
	  echo "Take its answers with: make android-answers"; \
	  echo "then see that the app's tests pass with them."; exit 1; }
	cd app && flutter pub get && flutter analyze && flutter test

android-apk: android-engine
	cd app && flutter pub get && flutter build apk --release --split-per-abi \
	  --target-platform $(ANDROID_APKS) --build-name=$(APP_VERSION) --build-number=$(APP_BUILD)

# One APK for every processor (app-release.apk): larger, for those who do
# not know which phone they have. Built after the others, from the same
# engine.
android-apk-universal: android-engine
	cd app && flutter build apk --release \
	  --target-platform $(ANDROID_APKS) --build-name=$(APP_VERSION) --build-number=$(APP_BUILD)

# Novra for Linux, for this machine's processor: a .deb and an .rpm in dist/
# with the app, the command line and the engine as the system's service
# (docs/linux.md).
linux-packages:
	scripts/linux-release.sh v$(APP_VERSION)

clean:
	rm -rf app/build app/android/app/libs

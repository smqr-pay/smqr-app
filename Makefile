# SMQR Pay mobile app (React Native CLI). Run from this folder: `make` or `make help` lists everything.
# Written for the GNU Make 3.81 that ships with macOS: no .ONESHELL, .RECIPEPREFIX or != here.

NPM ?= npm
GRADLE ?= ./gradlew
ADB ?= adb

ANDROID_DIR = android
IOS_DIR = ios

# The API the debug app talks to (run it from smqr-api with make dev).
API_PORT ?= 8080

ANDROID_APP_ID ?= ug.smqr.pay
APP_ID ?= $(ANDROID_APP_ID)
IOS_WORKSPACE ?= SmqrPay.xcworkspace
IOS_SCHEME ?= SmqrPay
IOS_UDID ?=
IOS_DESTINATION ?= generic/platform=iOS Simulator
# CocoaPods through Bundler only once the app pins it with a Gemfile.lock; otherwise the Homebrew pod.
POD ?= $(if $(wildcard Gemfile.lock),bundle exec pod,pod)

# Optional copy name: make apk name=smqr-pay-v0.1.apk
name ?=

ANDROID_GRADLE = cd "$(ANDROID_DIR)" && $(GRADLE)
DEBUG_APK = $(ANDROID_DIR)/app/build/outputs/apk/debug/app-debug.apk
RELEASE_APK = $(ANDROID_DIR)/app/build/outputs/apk/release/app-release.apk
RELEASE_AAB = $(ANDROID_DIR)/app/build/outputs/bundle/release/app-release.aab
PODS_MANIFEST = $(IOS_DIR)/Pods/Manifest.lock

# Every connected Android device or emulator, or a clear failure when there is none.
define adb_devices
$(ADB) start-server >/dev/null; \
devices=$$($(ADB) devices | awk 'NR > 1 && $$2 == "device" { print $$1 }'); \
if [ -z "$$devices" ]; then echo "No Android devices or emulators connected"; exit 1; fi
endef

.DEFAULT_GOAL := help
.PHONY: help deps info sync-smqr build-smqr check-android check-ios check-ios-workspace \
        start start-clean android android-reinstall reverse ios pods \
        build-android apk bundle ios-build build-ios install install-debug \
        test lint typecheck check js-bundle clean clean-android clean-ios reset devices screenshots

help:
	@echo "SMQR Pay mobile app"
	@echo ""
	@echo "Setup"
	@echo "  make deps              Install npm packages (also compiles vendor/smqr) and iOS pods"
	@echo "  make info              Show settings"
	@echo "  make sync-smqr         Copy @smqr/core from ../smqr-api and compile it (SMQR_CORE_DIR to override)"
	@echo ""
	@echo "Run (start the API first: make dev in smqr-api)"
	@echo "  make start             Start Metro"
	@echo "  make start-clean       Start Metro with an empty cache"
	@echo "  make android           Build and run the Android debug app"
	@echo "  make android-reinstall Remove the app and its data, then run Android debug"
	@echo "  make reverse           Forward Metro (8081) and the API ($(API_PORT)) to USB devices"
	@echo "  make ios               Install pods if needed, then run iOS debug"
	@echo "  make pods              Install or refresh iOS pods"
	@echo "  make devices           List Android devices and iOS simulators"
	@echo ""
	@echo "Build (see docs/DEPLOY.md before a release)"
	@echo "  make build-android     Android debug APK"
	@echo "  make apk               Android release APK"
	@echo "  make bundle            Android release AAB (Play Store)"
	@echo "  make ios-build         iOS Release for the simulator"
	@echo "  make install           Build and install the release APK on connected devices"
	@echo "  make install-debug     Build and install the debug APK on connected devices"
	@echo "  make js-bundle         Production Android JS bundle only (what CI checks)"
	@echo ""
	@echo "Quality"
	@echo "  make check             Typecheck, lint and test"
	@echo "  make screenshots       Capture screenshots from the booted iOS simulator (Metro must run)"
	@echo ""
	@echo "  make clean             Clean Android and iOS build outputs"
	@echo "  make reset             Reinstall npm packages and pods"
	@echo ""
	@echo "Overrides: APP_ID=$(APP_ID) IOS_SCHEME=$(IOS_SCHEME) IOS_UDID=<simulator UDID> API_PORT=$(API_PORT)"
	@echo "Examples: make apk name=smqr-pay-v0.1.apk    make ios IOS_UDID=<simulator UDID>"

# ---------- setup ----------

deps:
	$(NPM) ci
	@if [ "$$(uname)" = "Darwin" ]; then cd "$(IOS_DIR)" && $(POD) install; fi

info:
	@echo "Android application ID: $(APP_ID)"
	@echo "iOS workspace / scheme: $(IOS_WORKSPACE) / $(IOS_SCHEME)"
	@echo "iOS build destination:  $(IOS_DESTINATION)"
	@echo "CocoaPods command:      $(POD)"
	@echo "@smqr/core:             vendor/smqr $$(test -f vendor/smqr/dist/index.js && echo '(compiled)' || echo '(not compiled: run make build-smqr)')"

sync-smqr:
	$(NPM) run sync-smqr

build-smqr:
	$(NPM) run build:smqr

check-android:
	@test -f "$(ANDROID_DIR)/gradlew" || { echo "Android Gradle wrapper not found in $(ANDROID_DIR)"; exit 1; }

check-ios:
	@test -f "$(IOS_DIR)/Podfile" || { echo "iOS Podfile not found in $(IOS_DIR)"; exit 1; }

check-ios-workspace: check-ios
	@test -d "$(IOS_DIR)/$(IOS_WORKSPACE)" || { echo "$(IOS_DIR)/$(IOS_WORKSPACE) not found. Run make pods"; exit 1; }

# ---------- run ----------

start:
	$(NPM) start

start-clean:
	$(NPM) start -- --reset-cache

# APP_ID selects which installed package the React Native CLI launches.
# To rename the package itself, change applicationId in android/app/build.gradle.
android: check-android
	$(NPM) run android -- --appId "$(APP_ID)"

# An explicit reinstall removes the app's local data (session, keys) on every connected device.
android-reinstall: check-android
	@set -eu; $(adb_devices); \
	for device in $$devices; do \
		echo "Removing $(APP_ID) from $$device"; \
		$(ADB) -s "$$device" uninstall "$(APP_ID)" >/dev/null 2>&1 || true; \
	done
	$(NPM) run android -- --appId "$(APP_ID)"

# On a USB phone this makes the phone's localhost:8081 and localhost:$(API_PORT) reach this computer.
# The debug app reaches the API at 10.0.2.2 on Android (emulator only), so on a real phone set
# DEV_API in src/config.ts to http://localhost:$(API_PORT) or to your computer's Wi-Fi IP.
reverse:
	@set -eu; $(adb_devices); \
	for device in $$devices; do \
		$(ADB) -s "$$device" reverse tcp:8081 tcp:8081; \
		$(ADB) -s "$$device" reverse tcp:$(API_PORT) tcp:$(API_PORT); \
		echo "$$device: Metro 8081 and API $(API_PORT) forwarded"; \
	done

$(PODS_MANIFEST): $(IOS_DIR)/Podfile package-lock.json | check-ios
	cd "$(IOS_DIR)" && $(POD) install

pods: check-ios
	cd "$(IOS_DIR)" && $(POD) install

# React Native chooses an available simulator unless IOS_UDID is supplied.
ios: $(PODS_MANIFEST) check-ios-workspace
	$(NPM) run ios -- --scheme "$(IOS_SCHEME)" $(if $(IOS_UDID),--udid "$(IOS_UDID)")

devices:
	@echo "Android devices:"
	@$(ADB) devices
	@echo "iOS simulators:"
	@xcrun simctl list devices available

# ---------- build ----------

build-android: check-android
	$(ANDROID_GRADLE) :app:assembleDebug

apk: check-android
	$(ANDROID_GRADLE) :app:assembleRelease
	@test -f "$(RELEASE_APK)" || { echo "Release APK not found: $(RELEASE_APK)"; exit 1; }
	@if [ -n "$(name)" ]; then \
		cp "$(RELEASE_APK)" "$(dir $(RELEASE_APK))$(name)"; \
		echo "APK: $(dir $(RELEASE_APK))$(name)"; \
	else \
		echo "APK: $(RELEASE_APK)"; \
	fi

bundle: check-android
	$(ANDROID_GRADLE) :app:bundleRelease
	@test -f "$(RELEASE_AAB)" || { echo "Release AAB not found: $(RELEASE_AAB)"; exit 1; }
	@echo "AAB: $(RELEASE_AAB)"

# A generic simulator destination does not require a booted simulator.
ios-build: $(PODS_MANIFEST) check-ios-workspace
	cd "$(IOS_DIR)" && xcodebuild \
		-workspace "$(IOS_WORKSPACE)" \
		-scheme "$(IOS_SCHEME)" \
		-configuration Release \
		-destination "$(IOS_DESTINATION)" \
		CODE_SIGNING_ALLOWED=NO build

build-ios: ios-build

# adb install -r preserves app data when the installed signature is compatible.
install: apk
	@set -eu; $(adb_devices); \
	for device in $$devices; do \
		echo "Installing $(RELEASE_APK) on $$device"; \
		$(ADB) -s "$$device" install -r "$(RELEASE_APK)"; \
		path=$$($(ADB) -s "$$device" shell pm path "$(APP_ID)"); \
		if [ -z "$$path" ]; then echo "Package $(APP_ID) not found on $$device"; exit 1; fi; \
	done

install-debug: build-android
	@test -f "$(DEBUG_APK)" || { echo "Debug APK not found: $(DEBUG_APK)"; exit 1; }
	@set -eu; $(adb_devices); \
	for device in $$devices; do \
		echo "Installing $(DEBUG_APK) on $$device"; \
		$(ADB) -s "$$device" install -r "$(DEBUG_APK)"; \
		path=$$($(ADB) -s "$$device" shell pm path "$(APP_ID)"); \
		if [ -z "$$path" ]; then echo "Package $(APP_ID) not found on $$device"; exit 1; fi; \
	done

js-bundle:
	@mkdir -p build
	npx react-native bundle --platform android --dev false --entry-file index.js --bundle-output build/index.android.bundle

# ---------- quality ----------

test:
	$(NPM) test -- --runInBand --watchman=false --passWithNoTests

lint:
	$(NPM) run lint

typecheck:
	$(NPM) run typecheck

check: typecheck lint test

# Sets the showcase flag, captures every scene from the booted simulator, restores the flag.
# Writes docs/screenshots/*.png (README) and, when smqr-website sits next to this repo,
# its public/screenshots/*.jpg.
screenshots:
	node scripts/capture-screenshots.mjs

# ---------- clean ----------

clean: clean-android clean-ios
	rm -rf build vendor/smqr/dist

clean-android: check-android
	$(ANDROID_GRADLE) clean
	rm -rf "$(ANDROID_DIR)/.cxx" "$(ANDROID_DIR)/app/.cxx"

clean-ios: check-ios
	@if [ -d "$(IOS_DIR)/$(IOS_WORKSPACE)" ]; then \
		cd "$(IOS_DIR)" && xcodebuild -workspace "$(IOS_WORKSPACE)" -scheme "$(IOS_SCHEME)" clean; \
	fi
	rm -rf "$(IOS_DIR)/build"

# Keeps package-lock.json and Podfile.lock, so a reset stays reproducible.
reset:
	rm -rf node_modules vendor/smqr/dist \
		"$(ANDROID_DIR)/.cxx" "$(ANDROID_DIR)/app/.cxx" "$(ANDROID_DIR)/app/build" "$(ANDROID_DIR)/build" \
		"$(IOS_DIR)/Pods" "$(IOS_DIR)/build"
	$(NPM) ci
	cd "$(IOS_DIR)" && $(POD) install

#
# Makefile
#
# Created on 2026-12-22.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#

SHELL := /bin/bash

PROJECT = Skyclerk.xcodeproj
SCHEME = Skyclerk
CONFIGURATION ?= Debug
BUNDLE_ID = com.cloudmanic.skyclerk
DERIVED = build
APP = $(DERIVED)/Build/Products/$(CONFIGURATION)-iphonesimulator/Skyclerk.app
SECRETS = Skyclerk/App/Secrets.swift

# Pick a simulator by name (SIMULATOR=...) or by UDID (SIMULATOR_ID=...).
SIMULATOR ?= Skyclerk-Main
# Make cannot parse an unmatched bracket inside a function call.
OPEN := (
SIMULATOR_ID ?= $(shell xcrun simctl list devices available | grep -F "    $(SIMULATOR) $(OPEN)" | head -1 | grep -oE '[0-9A-F]{8}-[0-9A-F-]{27}')

# Where `make screenshot` writes.
SHOT ?= $(DERIVED)/screenshot.png

# Where `make shots` writes.
SHOTS ?= $(DERIVED)/shots

# Limit a test run, e.g. ONLY=SkyclerkTests/MoneyTests.
ONLY ?=

# Debug builds can talk to another server: SERVER=local, or SERVER=http://host:port.
# The TEST_RUNNER_ copies reach the UI tests, which hand them to the app.
SERVER ?=
ifneq ($(SERVER),)
SERVER_URL := $(if $(filter local,$(SERVER)),http://127.0.0.1:9090,$(SERVER))
CLIENT_ID ?= abc123wootsmobile
TURNSTILE_TOKEN ?= local-test-token
# The UI tests sign in as the seeded user of tools/local-backend unless the shell names another.
ifeq ($(SERVER),local)
TEST_EMAIL := $(or $(SKYCLERK_EMAIL),tester@example.com)
TEST_PASSWORD := $(or $(SKYCLERK_PASSWORD),local-test-pass-1)
BILLING_SCRIPT ?= $(CURDIR)/tools/local-backend/set-billing.sh
else
TEST_EMAIL := $(SKYCLERK_EMAIL)
TEST_PASSWORD := $(SKYCLERK_PASSWORD)
endif
export SIMCTL_CHILD_SKYCLERK_SERVER_URL := $(SERVER_URL)
export SIMCTL_CHILD_SKYCLERK_CLIENT_ID := $(CLIENT_ID)
export SIMCTL_CHILD_SKYCLERK_TURNSTILE_TOKEN := $(TURNSTILE_TOKEN)
export SIMCTL_CHILD_SKYCLERK_EMAIL := $(SKYCLERK_EMAIL)
export SIMCTL_CHILD_SKYCLERK_PASSWORD := $(SKYCLERK_PASSWORD)
export TEST_RUNNER_SKYCLERK_SERVER_URL := $(SERVER_URL)
export TEST_RUNNER_SKYCLERK_CLIENT_ID := $(CLIENT_ID)
export TEST_RUNNER_SKYCLERK_TURNSTILE_TOKEN := $(TURNSTILE_TOKEN)
export TEST_RUNNER_SKYCLERK_EMAIL := $(TEST_EMAIL)
export TEST_RUNNER_SKYCLERK_PASSWORD := $(TEST_PASSWORD)
# A script on this Mac called with <email> <status> <processor>. No API can set a subscription, so the billing tests need it.
export TEST_RUNNER_SKYCLERK_BILLING_SCRIPT := $(BILLING_SCRIPT)
endif

XCODEBUILD = xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration $(CONFIGURATION) \
	-destination 'platform=iOS Simulator,id=$(SIMULATOR_ID)' -derivedDataPath $(DERIVED) -collect-test-diagnostics never

# Keeps errors, warnings and results. The recipes set pipefail so a failed build still fails make.
FILTER = { grep -vE "Metadata extraction skipped|SKPaymentTransactionState" | grep -E "error:|warning:|✘|✔ Suite|Test run|was cancelled|Executed|\*\* " || true; }

.PHONY: help secrets generate check-sim build run demo gallery test uitest testflight shots typecheck logs screenshot clean open

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "%-12s %s\n", $$1, $$2}'

# A new worktree has no gitignored files, so take the secrets from the main checkout.
secrets:
	@if [ ! -f $(SECRETS) ]; then \
		main=$$(git worktree list --porcelain | head -1 | cut -d' ' -f2-); \
		if [ -f "$$main/$(SECRETS)" ]; then cp "$$main/$(SECRETS)" $(SECRETS); \
		else echo "Missing $(SECRETS). Copy Secrets.example.swift there and fill it in."; exit 1; fi; \
	fi

generate: secrets ## Generate the Xcode project from project.yml
	@xcodegen generate --quiet

check-sim:
	@test -n "$(SIMULATOR_ID)" || { echo "No simulator named '$(SIMULATOR)'. Create one with: xcrun simctl create \"$(SIMULATOR)\" \"iPhone 17 Pro\""; exit 1; }

build: check-sim generate ## Build for the simulator
	@set -o pipefail; $(XCODEBUILD) build 2>&1 | $(FILTER)

run: build ## Build, install and launch; production unless SERVER=local
	@$(MAKE) --no-print-directory launch

demo: build ## Same as run, but signed in to built-in sample data, with no network
	@SIMCTL_CHILD_SKYCLERK_DEMO=1 $(MAKE) --no-print-directory launch

gallery: build ## Launch straight into the component gallery
	@SIMCTL_CHILD_SKYCLERK_DEMO=1 SIMCTL_CHILD_SKYCLERK_GALLERY=1 $(MAKE) --no-print-directory launch

.PHONY: launch
launch: check-sim
	@# Booting hands these variables to every later app launch, which would override what the UI tests ask for.
	@env $$(env | sed -n 's/^\(SIMCTL_CHILD_[A-Z_]*\)=.*/-u \1/p') xcrun simctl boot $(SIMULATOR_ID) 2>/dev/null || true
	@xcrun simctl bootstatus $(SIMULATOR_ID) >/dev/null
	@xcrun simctl install $(SIMULATOR_ID) "$(APP)"
	@xcrun simctl launch --terminate-running-process $(SIMULATOR_ID) $(BUNDLE_ID)

test: check-sim generate ## Run the unit tests
	@set -o pipefail; $(XCODEBUILD) test -only-testing:$(or $(ONLY),SkyclerkTests) 2>&1 | $(FILTER)

uitest: check-sim generate ## Run the UI tests on sample data, or on a server with SERVER=local
	@set -o pipefail; $(XCODEBUILD) test -only-testing:$(or $(ONLY),SkyclerkUITests) 2>&1 | $(FILTER)

testflight: generate ## Archive the Release build and upload it to TestFlight
	@scripts/testflight.sh

shots: ## Save the pictures of the last test run, e.g. make shots SHOTS=/tmp/shots
	@python3 scripts/export-screenshots.py "$$(ls -td $(DERIVED)/Logs/Test/*.xcresult | head -1)" "$(SHOTS)"

# The asset names come from actool, which Xcode normally runs.
typecheck: secrets ## Type-check the app sources without a full build
	@mkdir -p $(DERIVED)/typecheck/out
	@xcrun actool Skyclerk/Resources/Assets.xcassets --compile $(DERIVED)/typecheck/out --platform iphonesimulator \
		--minimum-deployment-target 18.0 --target-device iphone --target-device ipad --bundle-identifier $(BUNDLE_ID) \
		--generate-swift-asset-symbols $(DERIVED)/typecheck/AssetSymbols.swift \
		--generate-asset-symbol-index $(DERIVED)/typecheck/index.plist >/dev/null
	@{ find Skyclerk -name '*.swift' -print0; printf '$(DERIVED)/typecheck/AssetSymbols.swift\0'; } | xargs -0 \
		xcrun -sdk iphonesimulator swiftc -typecheck -swift-version 6 -D DEBUG \
		-target arm64-apple-ios18.0-simulator && echo "Type-check OK"

logs: check-sim ## Stream the app's logs
	xcrun simctl spawn $(SIMULATOR_ID) log stream --level debug --style compact --predicate 'subsystem == "$(BUNDLE_ID)"'

screenshot: check-sim ## Save the simulator's screen, e.g. make screenshot SHOT=/tmp/a.png
	@mkdir -p "$(dir $(SHOT))"
	@xcrun simctl io $(SIMULATOR_ID) screenshot "$(SHOT)"

open: generate ## Open the project in Xcode
	open $(PROJECT)

clean: ## Remove build output and the generated project
	rm -rf $(DERIVED) $(PROJECT)

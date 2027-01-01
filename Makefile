# Build entry point. Run `make help` for the list of targets.
include tools/versions.env

TOOLS  := .tools
GODOT  := $(TOOLS)/godot
VENV   := $(TOOLS)/venv/bin
SOURCES := src test
BINARY := build/linux/rung-ho.x86_64

.DEFAULT_GOAL := help
.PHONY: help setup run run-phone edit assets import format lint test test-unit test-integration test-levels check \
	export-linux export-windows export-macos export-android package package-android clean

help: ## Show this help
	@grep -hE '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-18s %s\n", $$1, $$2}'

setup: ## Download the pinned toolchain into .tools/
	tools/setup.sh

run: import ## Run the game from source
	$(GODOT) --path .

run-phone: import ## Preview the phone version, with the mouse as a finger
	$(GODOT) --path . --windowed --resolution 1600x720 -- --phone

edit: ## Open the project in the Godot editor
	$(GODOT) --path . --editor

assets: ## Regenerate sprites, font and sounds
	$(VENV)/python tools/generate_assets.py

# A first import loads scripts before every asset is ready, so its errors are not real.
import: ## Import assets and refresh the script class cache
	@[ -d .godot/imported ] || $(GODOT) --headless --path . --import --quiet >/dev/null 2>&1
	@$(GODOT) --headless --path . --import --quiet

format: ## Format all GDScript
	$(VENV)/gdformat $(SOURCES)

lint: ## Check formatting and style
	$(VENV)/gdformat --check $(SOURCES)
	$(VENV)/gdlint $(SOURCES)

test-unit: import ## Run unit tests
	tools/run_tests.sh unit $(GUT_ARGS)

test-integration: import ## Run headless gameplay tests
	tools/run_tests.sh integration $(GUT_ARGS)

test-levels: import ## Play through and check every built-in level
	tools/run_tests.sh levels $(GUT_ARGS)

test: test-unit test-integration test-levels ## Run all tests

check: lint test ## Everything CI checks

export-linux: import ## Build the Linux release binary
	mkdir -p $(dir $(BINARY))
	$(GODOT) --headless --path . --export-release "Linux" $(BINARY)

export-windows: import ## Build the Windows release binary
	mkdir -p build/windows
	$(GODOT) --headless --path . --export-release "Windows" build/windows/rung-ho.exe

export-macos: import ## Build the macOS app, zipped, for Apple and Intel processors
	mkdir -p build/macos
	$(GODOT) --headless --path . --export-release "macOS" build/macos/rung-ho.zip

export-android: import ## Build an Android test .apk (needs `tools/setup.sh android`)
	mkdir -p build/android
	$(GODOT) --headless --path . --export-debug "Android" build/android/rung-ho-debug.apk

# The exports share a cache, so they run one after the other even under `make -j`.
package: ## Build the .deb, .rpm, Windows .zip and macOS .zip into build/packages/
	$(MAKE) export-linux
	$(MAKE) export-windows
	$(MAKE) export-macos
	tools/package.sh

package-android: import ## Build the signed release .apk into build/packages-android/
	tools/package_android.sh

clean: ## Remove build output and the import cache
	rm -rf build .godot

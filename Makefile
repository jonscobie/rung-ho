# Build entry point. Run `make help` for the list of targets.
include tools/versions.env

TOOLS  := .tools
GODOT  := $(TOOLS)/godot
VENV   := $(TOOLS)/venv/bin
SOURCES := src test
BINARY := build/linux/girder-panic.x86_64

.DEFAULT_GOAL := help
.PHONY: help setup run edit assets import format lint test test-unit test-integration test-levels check \
	export-linux package clean

help: ## Show this help
	@grep -hE '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-18s %s\n", $$1, $$2}'

setup: ## Download the pinned toolchain into .tools/
	tools/setup.sh

run: import ## Run the game from source
	$(GODOT) --path .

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

package: export-linux ## Build the .deb and .rpm into build/packages/
	tools/package_linux.sh

clean: ## Remove build output and the import cache
	rm -rf build .godot

#!/usr/bin/env bash
# Runs one test suite headlessly. Usage: tools/run_tests.sh unit|integration|levels [GUT options]
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
suite="$1"
shift
log="$root/.tools/test-$suite.log"

# Each suite gets its own user:// so tests never touch real settings or scores.
export XDG_DATA_HOME="$root/.tools/test-data/$suite"
mkdir -p "$XDG_DATA_HOME"

# The time limit turns a hung test into a failure.
# --fixed-fps makes physics independent of machine speed and faster than real time.
timeout "${TEST_TIMEOUT:-120}" "$root/.tools/godot" --headless --fixed-fps 60 --path "$root" -s addons/gut/gut_cmdln.gd \
	-gconfig= "-gdir=res://test/$suite" -ginclude_subdirs -gexit "$@" 2>&1 | tee "$log"

# GUT skips scripts that do not compile and still reports success.
if grep -qE 'Ignoring script|SCRIPT ERROR: (Parse|Compile) Error' "$log"; then
	echo "FAILED: a test script did not compile (see above)" >&2
	exit 1
fi

#!/usr/bin/env bash
# Prints the path of this version's release notes, and fails if they have not been written.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
notes="docs/releases/$(tools/version.sh).md"
if ! grep -q '[^[:space:]]' "$notes" 2>/dev/null; then
	echo "Write the release notes in $notes before tagging" >&2
	exit 1
fi
echo "$notes"

#!/usr/bin/env bash
# Prints the game's version. project.godot is the only place it is set.
# With a release tag as an argument, fails unless the tag matches: tools/version.sh v1.2.3
set -euo pipefail

version="$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$(dirname "${BASH_SOURCE[0]}")/../project.godot")"
[[ -n "$version" ]] || { echo "No version in project.godot" >&2; exit 1; }
if [[ $# -gt 0 && "$1" != "v$version" ]]; then
	echo "Tag $1 does not match version $version in project.godot" >&2
	exit 1
fi
echo "$version"

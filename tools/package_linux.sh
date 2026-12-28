#!/usr/bin/env bash
# Builds the .deb and .rpm from the exported binary. Run through `make package`.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
# project.godot is the only place the version is set.
VERSION="$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)"
export VERSION
[[ -n "$VERSION" ]] || { echo "No version in project.godot" >&2; exit 1; }

output=build/packages
rm -rf "$output"
mkdir -p "$output"
for format in deb rpm; do
	.tools/nfpm package --config packaging/linux/nfpm.yaml --packager "$format" --target "$output/"
done
(cd "$output" && sha256sum -- *.deb *.rpm >SHA256SUMS)

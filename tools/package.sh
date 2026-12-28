#!/usr/bin/env bash
# Packages the exported binaries for distribution. Run through `make package`.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
VERSION="$(tools/version.sh)"
export VERSION

output=build/packages
rm -rf "$output"
mkdir -p "$output"

for format in deb rpm; do
	.tools/nfpm package --config packaging/linux/nfpm.yaml --packager "$format" --target "$output/"
done

# A zip that unpacks into a single folder, with the licence notices beside the game.
folder="rung-ho-$VERSION-windows"
staging="build/$folder"
rm -rf "$staging"
mkdir -p "$staging"
cp build/windows/rung-ho.exe "$staging/"
cp LICENSE "$staging/LICENSE.txt"
cp THIRD_PARTY.md "$staging/THIRD_PARTY.txt"
cp packaging/GODOT_LICENSE.txt packaging/GODOT_COPYRIGHT.txt "$staging/"
python3 -m zipfile -c "$output/$folder-x86_64.zip" "$staging"
rm -rf "$staging"

(cd "$output" && sha256sum -- *.deb *.rpm *.zip >SHA256SUMS)

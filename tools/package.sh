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

# Godot has already zipped the signed app, so the notices go beside it without unpacking it.
macos="$output/rung-ho-$VERSION-macos-universal.zip"
cp build/macos/rung-ho.zip "$macos"
python3 - "$macos" <<'EOF'
import sys
import zipfile

NOTICES = {
    "LICENSE.txt": "LICENSE",
    "THIRD_PARTY.txt": "THIRD_PARTY.md",
    "GODOT_LICENSE.txt": "packaging/GODOT_LICENSE.txt",
    "GODOT_COPYRIGHT.txt": "packaging/GODOT_COPYRIGHT.txt",
}
with zipfile.ZipFile(sys.argv[1], "a", zipfile.ZIP_DEFLATED) as archive:
    for name, source in NOTICES.items():
        archive.write(source, name)
EOF

(cd "$output" && sha256sum -- *.deb *.rpm *.zip >SHA256SUMS)

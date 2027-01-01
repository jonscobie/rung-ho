#!/usr/bin/env bash
# Builds the signed release .apk into build/packages-android/. Run through `make package-android`.
# The signing key comes from these variables, which Godot reads:
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER (the key's alias) and _PASSWORD
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
# shellcheck source=tools/versions.env
source tools/versions.env

for name in PATH USER PASSWORD; do
	variable="GODOT_ANDROID_KEYSTORE_RELEASE_$name"
	[[ -n "${!variable:-}" ]] || {
		echo "$variable is not set. See \"Android releases\" in CONTRIBUTING.md." >&2
		exit 1
	}
done
[[ -s "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ]] || {
	echo "There is no signing key at $GODOT_ANDROID_KEYSTORE_RELEASE_PATH" >&2
	exit 1
}

[[ "$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD" != *'$'* ]] || {
	echo "Godot cannot use a signing password that contains a dollar sign" >&2
	exit 1
}

output=build/packages-android
apk="$output/rung-ho-$(tools/version.sh)-android-arm64.apk"
rm -rf "$output"
mkdir -p "$output"
.tools/godot --headless --path . --export-release "Android" "$apk"
rm -f "$apk.idsig" # only used for installing over a cable

# An unsigned or debug-signed package could never be updated, so make sure of the signature.
export JAVA_HOME="$PWD/.tools/jdk" PATH="$PWD/.tools/jdk/bin:$PATH"
certificate="$(".tools/android-sdk/build-tools/$BUILD_TOOLS_VERSION/apksigner" verify --print-certs "$apk")"
if grep -q "CN=Android Debug\|CN=Godot" <<<"$certificate"; then
	echo "The package is signed with a debug key" >&2
	exit 1
fi
grep "SHA-256" <<<"$certificate"

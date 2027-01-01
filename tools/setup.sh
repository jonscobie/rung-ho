#!/usr/bin/env bash
# Installs the pinned toolchain into .tools/. Nothing is installed system-wide.
# Safe to re-run: completed steps are skipped.
# Usage: tools/setup.sh [godot|templates|python|nfpm|android]...
# The default is everything except android. Installing android accepts Google's licence:
# https://developer.android.com/studio/terms
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=tools/versions.env
source "$root/tools/versions.env"

tools="$root/.tools"
cache="$tools/cache"
release="${GODOT_VERSION}-stable"
base_url="https://github.com/godotengine/godot/releases/download/${release}"
engine="Godot_v${release}_linux.x86_64"
templates="$tools/editor_data/export_templates/${GODOT_VERSION}.stable"
mkdir -p "$cache"

fetch() { # fetch <file name>: resumable download, renamed only when complete
	[[ -f "$cache/$1" ]] && return
	curl --fail --location --silent --show-error --retry 3 --continue-at - \
		--output "$cache/$1.part" "$base_url/$1"
	mv "$cache/$1.part" "$cache/$1"
}

fetch_verified() { # fetch_verified <file name>
	fetch "$1"
	local sums="$cache/SHA512-SUMS-$release.txt"
	(cd "$cache" && awk -v f="$1" '$2 == f || $2 == "*" f' "$sums" | sha512sum --check --strict --quiet) || {
		echo "Checksum mismatch: $1 (delete $cache/$1 and retry)" >&2
		return 1
	}
}

fetch_sums() {
	local sums="$cache/SHA512-SUMS-$release.txt"
	[[ -f "$sums" ]] && return
	curl --fail --location --silent --show-error --retry 3 --output "$sums.part" "$base_url/SHA512-SUMS.txt"
	mv "$sums.part" "$sums"
}

install_godot() {
	[[ -x "$tools/$engine" ]] || {
		fetch_verified "$engine.zip"
		unzip -oq "$cache/$engine.zip" -d "$tools"
		chmod +x "$tools/$engine"
	}
	ln -sfn "$engine" "$tools/godot"
	touch "$tools/._sc_" # self-contained mode: editor data stays in .tools/
	echo "godot: ready"
}

install_templates() {
	[[ -f "$templates/linux_release.x86_64" && -f "$templates/windows_release_x86_64.exe" &&
		-f "$templates/android_debug.apk" && -f "$templates/macos.zip" ]] || {
		local archive="Godot_v${release}_export_templates.tpz"
		fetch_verified "$archive"
		mkdir -p "$templates"
		unzip -ojq "$cache/$archive" 'templates/linux_*.x86_64' \
			'templates/windows_*_x86_64.exe' 'templates/android_*.apk' 'templates/macos.zip' \
			'templates/version.txt' -d "$templates"
		rm -f "$cache/$archive" # over 1 GB and no longer needed
	}
	echo "templates: ready"
}

install_python() {
	# A venv stores its own path, so it stops working if the project folder is moved or renamed.
	grep -qsF "$tools/venv/bin/python" "$tools/venv/bin/pip" || python3 -m venv --clear "$tools/venv"
	"$tools/venv/bin/pip" install --quiet --disable-pip-version-check \
		"gdtoolkit==${GDTOOLKIT_VERSION}" "pillow==${PILLOW_VERSION}"
	echo "python: ready"
}

install_nfpm() {
	local archive="nfpm_${NFPM_VERSION}_Linux_x86_64.tar.gz"
	[[ -x "$tools/nfpm" && "$("$tools/nfpm" --version)" == *"$NFPM_VERSION"* ]] || {
		curl --fail --location --silent --show-error --retry 3 --output "$cache/$archive" \
			"https://github.com/goreleaser/nfpm/releases/download/v${NFPM_VERSION}/$archive"
		echo "$NFPM_SHA256  $cache/$archive" | sha256sum --check --strict --quiet
		tar --extract --gzip --file "$cache/$archive" --directory "$tools" nfpm
	}
	echo "nfpm: ready"
}

fetch_pinned() { # fetch_pinned <url> <sha256> <file name>
	curl --fail --location --silent --show-error --retry 3 --output "$cache/$3" "$1"
	echo "$2  $cache/$3" | sha256sum --check --strict --quiet
}

unpack_android() { # unpack_android <archive> <folder in the archive> <target>
	rm -rf "$cache/unpack-$1" "$3"
	mkdir -p "$cache/unpack-$1" "$(dirname "$3")"
	unzip -q "$cache/$1" -d "$cache/unpack-$1"
	mv "$cache/unpack-$1/$2" "$3"
	rmdir "$cache/unpack-$1"
	rm "$cache/$1"
}

write_android_paths() { # write_android_paths <sdk>: Godot only reads these from its own settings
	local settings="$tools/editor_data/editor_settings-${GODOT_VERSION%.*}.tres"
	mkdir -p "$tools/editor_data"
	[[ -f "$settings" ]] || printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' >"$settings"
	sed -i '/^export\/android\/\(java\|android\)_sdk_path = /d' "$settings"
	sed -i "/^\[resource\]/a export/android/java_sdk_path = \"$tools/jdk\"\nexport/android/android_sdk_path = \"$1\"" \
		"$settings"
}

install_android() {
	local google="https://dl.google.com/android/repository" sdk="$tools/android-sdk"
	[[ -x "$tools/jdk/bin/java" ]] || {
		fetch_pinned "$JDK_URL" "$JDK_SHA256" jdk.tar.gz
		mkdir -p "$tools/jdk"
		tar --extract --gzip --file "$cache/jdk.tar.gz" --directory "$tools/jdk" --strip-components=1
		rm "$cache/jdk.tar.gz"
	}
	[[ -x "$sdk/platform-tools/adb" ]] || {
		fetch_pinned "$google/$PLATFORM_TOOLS_ZIP" "$PLATFORM_TOOLS_SHA256" platform-tools.zip
		unpack_android platform-tools.zip platform-tools "$sdk/platform-tools"
	}
	[[ -f "$sdk/build-tools/$BUILD_TOOLS_VERSION/apksigner" ]] || {
		fetch_pinned "$google/$BUILD_TOOLS_ZIP" "$BUILD_TOOLS_SHA256" build-tools.zip
		unpack_android build-tools.zip "$BUILD_TOOLS_FOLDER" "$sdk/build-tools/$BUILD_TOOLS_VERSION"
	}
	write_android_paths "$sdk"
	echo "android: ready"
}

steps=("$@")
[[ ${#steps[@]} -gt 0 ]] || steps=(godot templates python nfpm)
fetch_sums
pids=()
for step in "${steps[@]}"; do
	case "$step" in
		godot | templates | python | nfpm | android) "install_$step" & pids+=($!) ;;
		*) echo "Unknown step: $step" >&2; exit 2 ;;
	esac
done
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
exit "$status"

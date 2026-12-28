#!/usr/bin/env bash
# Installs the pinned toolchain into .tools/. Nothing is installed system-wide.
# Safe to re-run: completed steps are skipped.
# Usage: tools/setup.sh [godot|templates|python|nfpm]...   (default: all)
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
	[[ -f "$templates/linux_release.x86_64" && -f "$templates/windows_release_x86_64.exe" ]] || {
		local archive="Godot_v${release}_export_templates.tpz"
		fetch_verified "$archive"
		mkdir -p "$templates"
		unzip -ojq "$cache/$archive" 'templates/linux_*.x86_64' \
			'templates/windows_*_x86_64.exe' 'templates/version.txt' -d "$templates"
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

steps=("$@")
[[ ${#steps[@]} -gt 0 ]] || steps=(godot templates python nfpm)
fetch_sums
pids=()
for step in "${steps[@]}"; do
	case "$step" in
		godot | templates | python | nfpm) "install_$step" & pids+=($!) ;;
		*) echo "Unknown step: $step" >&2; exit 2 ;;
	esac
done
status=0
for pid in "${pids[@]}"; do wait "$pid" || status=1; done
exit "$status"

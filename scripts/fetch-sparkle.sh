#!/bin/bash
set -euo pipefail

sparkle_version=2.10.1
sparkle_sha256=1a856d2a9edb8e628de88121d7be04cf0e2167f8641650b78fca00b14244cf27
project_directory="$(cd -- "$(/usr/bin/dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cache_directory="${project_directory}/build/dependencies"
archive="${cache_directory}/Sparkle-${sparkle_version}.tar.xz"

verify_archive() {
    printf '%s  %s\n' "$sparkle_sha256" "$1" | /usr/bin/shasum -a 256 --check --status
}

if [[ ! -f "$archive" ]] || ! verify_archive "$archive"; then
    /bin/mkdir -p "$cache_directory"
    temporary_archive="$(/usr/bin/mktemp "${cache_directory}/.sparkle.XXXXXXXX")"
    trap '/bin/rm -f -- "$temporary_archive"' EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM

    printf 'Downloading Sparkle %s…\n' "$sparkle_version" >&2
    /usr/bin/curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --connect-timeout 15 --max-time 120 --retry 2 \
        --output "$temporary_archive" \
        "https://github.com/sparkle-project/Sparkle/releases/download/${sparkle_version}/Sparkle-${sparkle_version}.tar.xz"
    if ! verify_archive "$temporary_archive"; then
        printf 'The Sparkle download does not match its pinned checksum.\n' >&2
        exit 1
    fi
    /bin/mv -f -- "$temporary_archive" "$archive"
fi

printf '%s\n' "$archive"

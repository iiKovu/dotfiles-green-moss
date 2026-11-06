#!/usr/bin/env bash
# Clipboard entries for the launcher
set -uo pipefail

tr_() { printf '%s' "$1"; }

cache="${XDG_CACHE_HOME:-$HOME/.cache}/cliphist/thumbs"

LIMIT=150

PREVIEW=200

list() {
    mkdir -p "$cache"
    local lines=()
    mapfile -t lines < <(cliphist -preview-width "$PREVIEW" list)
    local line id preview thumb label clean
    for line in "${lines[@]:0:$LIMIT}"; do
        id="${line%%$'\t'*}"
        preview="${line#*$'\t'}"

        if [[ $preview == *"binary data"* && $preview =~ (png|jpeg|jpg|gif|bmp|webp|tiff) ]]; then
            thumb="$cache/$id.png"
            [ -s "$thumb" ] || cliphist decode "$id" 2>/dev/null \
                | magick - -thumbnail 200x200 "$thumb" 2>/dev/null
            [ -s "$thumb" ] || thumb="-"

            label="$(tr_ Imagen Image)"
            [[ $preview =~ ([0-9]+)x([0-9]+) ]] && label="$label  ${BASH_REMATCH[1]}×${BASH_REMATCH[2]}"
            [[ $preview =~ ([0-9.]+)[[:space:]]?([KMG]iB) ]] && label="$label  ·  ${BASH_REMATCH[1]} ${BASH_REMATCH[2]}"

            printf '%s\timage\t%s\t%s\n' "$id" "$thumb" "$label"
        else
            clean=${preview//$'\t'/ }
            printf '%s\ttext\t-\t%s\n' "$id" "${clean//$'\r'/ }"
        fi
    done
}

case "${1:-list}" in
    list)
        list
        ;;
    copy)
        [ -n "${2:-}" ] || exit 1
        cliphist decode "$2" | wl-copy
        ;;
    delete)
        [ -n "${2:-}" ] || exit 1
        cliphist list | grep -m1 -P "^$2\t" | cliphist delete
        ;;
    *)
        echo "$(tr_ "uso: cliphist-tool.sh list|copy <id>|delete <id>" "usage: cliphist-tool.sh list|copy <id>|delete <id>")" >&2
        exit 2
        ;;
esac

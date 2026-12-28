#!/usr/bin/env bash
set -euo pipefail

# fzf preview & external-viewer helper (AGENTS.md 5.1.2)
# Usage:
#   preview.sh <path>          Print preview output for fzf
#   preview.sh --open <path>   Open PDFs in zathura and images in imv

OPEN_MODE=false
if [[ "${1:-}" == "--open" ]]; then
    OPEN_MODE=true
    shift
fi

target="${1:-}"
if [[ -z "$target" || ! -e "$target" ]]; then
    exit 0
fi

lowercase_ext() {
    local base="${1##*/}"
    if [[ "$base" == *.* ]]; then
        printf '%s' "${base##*.}" | tr '[:upper:]' '[:lower:]'
    fi
}

ext="$(lowercase_ext "$target")"
mime=""
if command -v file >/dev/null 2>&1; then
    mime="$(file --brief --mime-type --dereference -- "$target" 2>/dev/null || true)"
fi

is_pdf() {
    [[ "$mime" == "application/pdf" || "$ext" == "pdf" ]]
}

is_image() {
    [[ "$mime" == image/* ]] && return 0
    case "$ext" in
        png|jpg|jpeg|gif|webp|bmp|tif|tiff|svg|ico|avif|heic) return 0 ;;
        *) return 1 ;;
    esac
}

is_json() {
    [[ "$mime" == "application/json" || "$mime" == "application/ld+json" || "$mime" == "text/json" || "$ext" == "json" ]]
}

open_external() {
    if is_pdf && command -v zathura >/dev/null 2>&1; then
        setsid -f zathura -- "$target" >/dev/null 2>&1
    elif is_image && command -v imv >/dev/null 2>&1; then
        setsid -f imv -- "$target" >/dev/null 2>&1
    fi
}

preview_file_info() {
    if command -v file >/dev/null 2>&1; then
        file --brief --dereference -- "$target"
    else
        printf 'No preview available for: %s\n' "$target"
    fi
}

preview_text() {
    if command -v bat >/dev/null 2>&1; then
        bat --color=always --decorations=always --style=numbers --paging=never --line-range=:500 -- "$target"
    else
        head -n 500 -- "$target"
    fi
}

if [[ "$OPEN_MODE" == true ]]; then
    open_external
    exit 0
fi

# Directories
if [[ -d "$target" ]]; then
    if command -v eza >/dev/null 2>&1; then
        eza --tree --level=2 --color=always -- "$target"
    else
        ls -la --color=always -- "$target"
    fi
    exit 0
fi

# Empty files
if [[ -f "$target" && ! -s "$target" ]]; then
    printf '(empty file)\n'
    exit 0
fi

# PDFs (text preview when available; external viewer for visual inspection)
if is_pdf; then
    printf '[PDF] Press Ctrl-O to open in zathura\n\n'
    if command -v pdftotext >/dev/null 2>&1; then
        output="$(pdftotext -l 10 -layout -- "$target" - 2>/dev/null || true)"
        if [[ "$output" =~ [^[:space:]] ]]; then
            printf '%s\n' "$output"
            exit 0
        fi
    fi
    preview_file_info
    exit 0
fi

# Images (inline preview via Kitty icat; external viewer for full inspection)
if is_image; then
    printf '[Image] Press Ctrl-O to open in imv\n'
    if [[ -n "${KITTY_WINDOW_ID:-}" ]] && command -v kitten >/dev/null 2>&1; then
        cols="${FZF_PREVIEW_COLUMNS:-60}"
        rows="${FZF_PREVIEW_LINES:-25}"
        if [[ "$cols" =~ ^[0-9]+$ && "$rows" =~ ^[0-9]+$ ]]; then
            cols=$((10#$cols))
            rows=$((10#$rows))
            if (( rows > 4 )); then
                rows=$(( rows - 3 ))
            fi
        else
            cols=60
            rows=22
        fi
        printf '\n'
        kitten icat --clear --transfer-mode=memory --unicode-placeholder --stdin=no --place="${cols}x${rows}@0x0" -- "$target" 2>/dev/null | sed '$d' | sed $'$s/$/\e[m/' || true
    else
        printf '\n'
    fi
    preview_file_info
    exit 0
fi

# JSON
if is_json && command -v jq >/dev/null 2>&1; then
    if jq -C . -- "$target" 2>/dev/null; then
        exit 0
    fi
fi

# Text & code
encoding=""
if command -v file >/dev/null 2>&1; then
    encoding="$(file --brief --mime-encoding --dereference -- "$target" 2>/dev/null || true)"
fi

if [[ "$mime" == text/* || ( -n "$encoding" && "$encoding" != "binary" ) ]]; then
    preview_text
    exit 0
fi

# Binary / fallback
preview_file_info

#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"

DEFAULT_APPS=(
    "alacritty"
    "kitty"
    "fish"
    "mango"
    "noctalia"
    "starship"
    "swaync"
    "waybar"
    "fastfetch"
    "yazi"
    "fzf"
)

# Check whether a target path is already managed by git (either a symlink into
# this dotfiles repo or a directory inside a git work tree).
is_git_managed() {
    local target="$1"

    if [[ -L "$target" ]]; then
        local resolved
        resolved="$(readlink -f "$target" 2>/dev/null || true)"
        [[ "$resolved" == "$DOTFILES_DIR"/* ]] && return 0
    fi

    if [[ -d "$target" ]] && git -C "$target" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        return 0
    fi

    return 1
}

# Back up an existing non-git-managed target to <target>.bak (with timestamp
# suffix if <target>.bak already exists).
backup_target() {
    local target="$1"
    local backup="${target}.bak"

    if [[ -e "$backup" || -L "$backup" ]]; then
        backup="${target}.bak.$(date +%Y%m%d%H%M%S)"
    fi

    mv "$target" "$backup"
    echo "Backed up '$target' -> '$backup'."
}

link_app() {
    local app="$1"
    local src="$DOTFILES_DIR/$app"
    local dest="$CONFIG_DIR/$app"

    if [[ ! -e "$src" ]]; then
        echo "Warning: '$src' not found in dotfiles, skipping."
        return 0
    fi

    if [[ -L "$dest" ]] && [[ "$(readlink -f "$dest" 2>/dev/null || true)" == "$(readlink -f "$src")" ]]; then
        echo "Already linked: '$dest' -> '$src'."
        return 0
    fi

    if [[ -e "$dest" || -L "$dest" ]]; then
        read -rp "Configuration for '$app' already exists at '$dest'. Replace it? [y/n]: " answer
        if [[ ! "$answer" =~ ^[Yy]$ ]]; then
            echo "Skipping '$app'."
            return 0
        fi

        if is_git_managed "$dest"; then
            rm -rf "$dest"
        else
            backup_target "$dest"
        fi
    fi

    ln -s "$src" "$dest"
    echo "Linked '$src' -> '$dest'."
}

main() {
    local apps=("$@")
    if [[ ${#apps[@]} -eq 0 ]]; then
        apps=("${DEFAULT_APPS[@]}")
    fi

    echo "install.sh will symlink configurations into '$CONFIG_DIR' for: ${apps[*]}"
    read -rp "Are you sure to continue? [Y/n]: " ans

    if [[ ! "${ans:-Y}" =~ ^[Yy]$ ]]; then
        exit 1
    fi

    mkdir -p "$CONFIG_DIR"

    for app in "${apps[@]}"; do
        link_app "$app"
    done
}

main "$@"

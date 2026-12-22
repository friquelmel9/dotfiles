#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"

APPS=(
    "alacritty"
    "fish"
    "mango"
    "noctalia"
)

echo "install.sh script will create configurations for each app inside the dotfiles"
read -rp "Are you sure to continue? [Y/n]: " ans

if [[ ! "$ans" =~ ^[Yy]$ ]]; then
	exit 1
fi

mkdir -p "$CONFIG_DIR"

for app in "${APPS[@]}"; do
    src="$DOTFILES_DIR/$app"
    dest="$CONFIG_DIR/$app"

    if [[ ! -e "$src" ]]; then
        echo "Warning: '$src' not found in dotfiles, skipping."
        continue
    fi

    if [[ -e "$dest" || -L "$dest" ]]; then
        read -rp "Configuration for '$app' already exists at '$dest'. Replace it? [y/n]: " answer
        if [[ ! "$answer" =~ ^[Yy]$ ]]; then
            echo "Skipping '$app'."
            continue
        fi
        rm -rf "$dest"
    fi

    ln -s "$src" "$CONFIG_DIR"
    echo "Linked '$src' -> '$dest'."
done

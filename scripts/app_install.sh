#!/usr/bin/env bash
set -euo pipefail

# Modular installer for Section 1.3 (Main applications) in AGENTS.md.
# Designed to stay consistent across this PC and a fresh laptop (CachyOS / Arch):
# - Prefers `cachyos-extra-v3/<pkg>` whenever that repo is enabled and has the package.
# - Updates already installed packages/services via `yay -Syu --needed`.
# - Marks selected packages previously installed as dependencies (`--asexplicit`)
#   so removing meta-packages (e.g. `cachyos-mango-noctalia`) won't uninstall them.
# - Does NOT modify any application configuration files.

CORE_DESKTOP_PKGS=(
    "mangowm"
    "waybar"
    "alacritty"
    "kitty"
    "fish"
    "starship"
    "rofi"
    "swaync"
    "polkit-gnome"
    "cliphist"
    "wl-clipboard"
    "grim"
    "slurp"
    "swayidle"
    "swaylock"
    "swaybg"
    "playerctl"
    "capitaine-cursors"
)

SERVICES_PKGS=(
    "networkmanager"
    "bluez"
    "bluez-utils"
    "pipewire"
    "pipewire-pulse"
    "wireplumber"
    "pavucontrol"
    "brightnessctl"
    "wlr-randr"
    "gnome-keyring"
    "xdg-desktop-portal"
    "xdg-desktop-portal-wlr"
    "xdg-desktop-portal-gtk"
)

USER_APPS_PKGS=(
    "obsidian"
    "yazi"
    "fzf"
    "neovim"
    "ticktick"
    "brave-bin"
    "vesktop-bin"
    "steam"
)

SYSTEM_SERVICES=(
    "NetworkManager.service"
    "bluetooth.service"
)

DRY_RUN=false
HAS_CACHYOS_EXTRA_V3=false

usage() {
    cat <<EOF
Usage: ./app_install.sh [OPTIONS] [GROUP...]

Install and update main applications/services using yay (without editing configs).

Groups:
  core      Compositor, bar, terminal, launcher, notifications, lock, wallpaper, media
  services  Network, Bluetooth, audio, brightness, portals, keyring, display tool
  apps      Obsidian, Yazi, fzf, Neovim, TickTick, Brave, Vesktop, Steam

Options:
  --dry-run   Resolve packages and print what would run without changing the system
  -h, --help  Show this help message

With no GROUP arguments, all groups are considered interactively.
EOF
}

check_yay() {
    if ! command -v yay >/dev/null 2>&1; then
        echo "Error: 'yay' is not installed." >&2
        echo "Install yay first (e.g., on CachyOS: sudo pacman -S yay, or build yay-bin from AUR)." >&2
        exit 1
    fi
}

detect_repos() {
    if command -v pacman-conf >/dev/null 2>&1 && pacman-conf --repo-list | grep -qx "cachyos-extra-v3"; then
        HAS_CACHYOS_EXTRA_V3=true
    fi
}

# Prefer cachyos-extra-v3/<pkg> when the repo is enabled and ships the package;
# otherwise keep bare <pkg> (covers extra-only, multilib, cachyos, and AUR packages).
resolve_pkg() {
    local pkg="$1"
    if [[ "$HAS_CACHYOS_EXTRA_V3" == true ]] && pacman -Si "cachyos-extra-v3/${pkg}" >/dev/null 2>&1; then
        echo "cachyos-extra-v3/${pkg}"
    else
        echo "$pkg"
    fi
}

check_multilib_for_steam() {
    local pkgs=("$@")
    local has_steam=false
    for p in "${pkgs[@]}"; do
        [[ "$p" == "steam" ]] && has_steam=true && break
    done
    if [[ "$has_steam" == true ]] && command -v pacman-conf >/dev/null 2>&1; then
        if ! pacman-conf --repo-list | grep -qx "multilib"; then
            echo "Warning: '[multilib]' repo is not enabled in /etc/pacman.conf; 'steam' requires it." >&2
        fi
    fi
}

prompt_yn() {
    local prompt="$1"
    local default="${2:-Y}"
    local ans
    read -rp "$prompt" ans
    ans="${ans:-$default}"
    [[ "$ans" =~ ^[Yy]$ ]]
}

group_packages() {
    local group="$1"
    case "$group" in
        core)     printf '%s\n' "${CORE_DESKTOP_PKGS[@]}" ;;
        services) printf '%s\n' "${SERVICES_PKGS[@]}" ;;
        apps)     printf '%s\n' "${USER_APPS_PKGS[@]}" ;;
        *)
            echo "Error: Unknown group '$group'. Valid groups: core, services, apps." >&2
            exit 1
            ;;
    esac
}

mark_explicit_if_needed() {
    local pkgs=("$@")
    local to_mark=()
    local pkg reason

    for pkg in "${pkgs[@]}"; do
        if pacman -Q "$pkg" >/dev/null 2>&1; then
            reason="$(pacman -Qi "$pkg" 2>/dev/null | awk -F': ' '/^Install Reason/{print $2}')"
            if [[ "$reason" == "Installed as a dependency"* ]]; then
                to_mark+=("$pkg")
            fi
        fi
    done

    if [[ ${#to_mark[@]} -eq 0 ]]; then
        return 0
    fi

    echo "Packages currently installed as dependencies to mark explicit: ${to_mark[*]}"
    if [[ "$DRY_RUN" == true ]]; then
        echo "[dry-run] sudo pacman -D --asexplicit ${to_mark[*]}"
        return 0
    fi

    sudo pacman -D --asexplicit "${to_mark[@]}"
}

enable_services() {
    local svc state
    local to_enable=()

    for svc in "${SYSTEM_SERVICES[@]}"; do
        if systemctl list-unit-files "$svc" >/dev/null 2>&1; then
            state="$(systemctl is-enabled "$svc" 2>/dev/null || true)"
            if [[ "$state" != "enabled" ]]; then
                to_enable+=("$svc")
            fi
        fi
    done

    if [[ ${#to_enable[@]} -eq 0 ]]; then
        echo "System services already enabled: ${SYSTEM_SERVICES[*]}"
        return 0
    fi

    echo "Services not yet enabled: ${to_enable[*]}"
    if [[ "$DRY_RUN" == true ]]; then
        echo "[dry-run] sudo systemctl enable --now ${to_enable[*]}"
        return 0
    fi

    if prompt_yn "Enable and start these services now? [Y/n]: " "Y"; then
        sudo systemctl enable --now "${to_enable[@]}"
    else
        echo "Skipping service enablement."
    fi
}

main() {
    local requested_groups=()

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                requested_groups+=("$1")
                shift
                ;;
        esac
    done

    if [[ ${#requested_groups[@]} -eq 0 ]]; then
        requested_groups=("core" "services" "apps")
    fi

    # Validate group names up front before any prompts.
    for g in "${requested_groups[@]}"; do
        group_packages "$g" >/dev/null
    done

    check_yay
    detect_repos

    echo "app_install.sh will install/update Section 1.3 packages using yay."
    echo "Groups available: ${requested_groups[*]}"
    if [[ "$HAS_CACHYOS_EXTRA_V3" == true ]]; then
        echo "Repo preference: cachyos-extra-v3 (when available), with fallback to extra/multilib/cachyos/AUR."
    else
        echo "Repo preference: system default repositories / AUR."
    fi

    if [[ "$DRY_RUN" != true ]]; then
        if ! prompt_yn "Continue? [Y/n]: " "Y"; then
            echo "Aborted."
            exit 0
        fi
    fi

    local selected_raw=()
    local selected_resolved=()
    local services_selected=false

    for g in "${requested_groups[@]}"; do
        local pkgs=()
        mapfile -t pkgs < <(group_packages "$g")

        echo ""
        echo "[$g] Packages: ${pkgs[*]}"

        if [[ "$DRY_RUN" != true ]]; then
            if ! prompt_yn "Include group '$g'? [Y/n]: " "Y"; then
                echo "Skipping '$g'."
                continue
            fi
        fi

        [[ "$g" == "services" ]] && services_selected=true
        for p in "${pkgs[@]}"; do
            selected_raw+=("$p")
            selected_resolved+=("$(resolve_pkg "$p")")
        done
    done

    if [[ ${#selected_raw[@]} -eq 0 ]]; then
        echo "No groups selected. Nothing to do."
        exit 0
    fi

    check_multilib_for_steam "${selected_raw[@]}"

    echo ""
    echo "Resolved targets (${#selected_resolved[@]}):"
    printf '  %s\n' "${selected_resolved[@]}"
    echo ""

    if [[ "$DRY_RUN" == true ]]; then
        echo "[dry-run] yay -Syu --needed ${selected_resolved[*]}"
    else
        yay -Syu --needed "${selected_resolved[@]}"
    fi

    mark_explicit_if_needed "${selected_raw[@]}"

    if [[ "$services_selected" == true ]]; then
        enable_services
    fi

    echo "Done."
}

main "$@"

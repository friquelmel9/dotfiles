#!/usr/bin/env bash
set -euo pipefail

OS_RELEASE="/etc/os-release"
[[ -r "$OS_RELEASE" ]] || exit 1

distro_id=""
pretty_name=""
while IFS='=' read -r key value; do
    value="${value#\"}"
    value="${value%\"}"
    value="${value#\'}"
    value="${value%\'}"
    case "$key" in
        ID) distro_id="${value,,}" ;;
        PRETTY_NAME) pretty_name="$value" ;;
    esac
done < "$OS_RELEASE"

# Map /etc/os-release ID values to their logo path (add more distros here).
case "$distro_id" in
    cachyos)
        icon="/usr/share/icons/cachyos.svg"
        ;;
    *)
        exit 1
        ;;
esac

[[ -r "$icon" ]] || exit 1

# Output format required by waybar-image(5): <path>\n<tooltip>
printf '%s\n%s\n' "$icon" "${pretty_name:-$distro_id}"

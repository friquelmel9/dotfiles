#!/usr/bin/env bash
set -euo pipefail

# Stream swaync notifications for Waybar's custom/notification module.
# Displays bell icon + superscript unread count (1-9), or '*' when > 9.

if ! command -v swaync-client >/dev/null 2>&1; then
    printf '{"text":"󰂛","alt":"unavailable","tooltip":"swaync is not installed","class":["dnd","unavailable"]}\n'
    exit 0
fi

swaync-client -swb | jq --unbuffered -c '
    (.text // "0" | tonumber? // 0) as $count |
    (.alt // "") as $alt |
    (if ($alt | contains("dnd")) then "󰂛" else "󰂚" end) as $icon |
    (
        if $count == 0 then
            $icon
        elif $count > 9 then
            "\($icon)<sup>*</sup>"
        else
            "\($icon)<sup>\($count)</sup>"
        end
    ) as $display |
    {
        text: $display,
        alt: $alt,
        tooltip: (.tooltip // (if $count == 1 then "1 Notification" else "\($count) Notifications" end)),
        class: (if (.class | type) == "array" then .class else [(.class // "none")] end)
    }
'

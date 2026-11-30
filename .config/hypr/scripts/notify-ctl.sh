#!/usr/bin/env bash
# Unified notification daemon controller (SwayNC <-> Mako based on features.lua).
set -euo pipefail

FEATURES_FILE="$HOME/.config/hypr/conf/features.lua"

desired_backend="mako"
if [[ -f "$FEATURES_FILE" ]]; then
    parsed=$(sed -n 's/^[[:space:]]*notifications[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$FEATURES_FILE" | head -n1)
    [[ -n "$parsed" ]] && desired_backend="$parsed"
fi

active_backend() {
    if [[ "$desired_backend" == "swaync" ]] && command -v swaync >/dev/null 2>&1 && command -v swaync-client >/dev/null 2>&1; then
        echo "swaync"
    else
        echo "mako"
    fi
}

backend="$(active_backend)"
cmd="${1:-start}"

case "$cmd" in
    start)
        if [[ "$backend" == "swaync" ]]; then
            pkill -x mako 2>/dev/null || true
            if ! pgrep -x swaync >/dev/null 2>&1; then
                setsid -f swaync </dev/null >/dev/null 2>&1
            fi
        else
            pkill -x swaync 2>/dev/null || true
            if ! pgrep -x mako >/dev/null 2>&1; then
                setsid -f mako </dev/null >/dev/null 2>&1
            fi
        fi
        ;;
    dnd-on)
        if [[ "$backend" == "swaync" ]]; then
            swaync-client -dn >/dev/null 2>&1 || true
        else
            makoctl mode -a do-not-disturb >/dev/null 2>&1 || true
        fi
        ;;
    dnd-off)
        if [[ "$backend" == "swaync" ]]; then
            swaync-client -df >/dev/null 2>&1 || true
        else
            makoctl mode -r do-not-disturb >/dev/null 2>&1 || true
        fi
        ;;
    dnd-toggle)
        if [[ "$backend" == "swaync" ]]; then
            dnd_state=$(swaync-client -D 2>/dev/null || echo "false")
            swaync-client -d >/dev/null 2>&1 || true
            if [[ "$dnd_state" == "true" ]]; then
                notify-send -t 1500 "SwayNC" "Notifications resumed"
            fi
        else
            makoctl mode -t do-not-disturb >/dev/null 2>&1 || true
            if ! makoctl mode 2>/dev/null | grep -qx do-not-disturb; then
                notify-send -t 1500 "Mako" "Notifications resumed"
            fi
        fi
        ;;
    panel)
        if [[ "$backend" == "swaync" ]]; then
            swaync-client -t -sw >/dev/null 2>&1 || true
        else
            notify-send -t 2500 "Notifications" "Notification drawer requires swaync (sudo pacman -S swaync)"
        fi
        ;;
    backend)
        echo "$backend"
        ;;
    *)
        echo "Usage: $0 {start|dnd-on|dnd-off|dnd-toggle|panel|backend}" >&2
        exit 1
        ;;
esac

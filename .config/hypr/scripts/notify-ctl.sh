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

swaync_ctl() {
    pgrep -x swaync >/dev/null 2>&1 || return 1
    timeout 2 swaync-client "$@"
}

if pgrep -x quickshell >/dev/null 2>&1 && [[ "$cmd" != "backend" ]]; then
    case "$cmd" in
        start)
            exit 0
            ;;
        dnd-on)
            quickshell ipc call shell setDnd on >/dev/null 2>&1 || true
            exit 0
            ;;
        dnd-off)
            quickshell ipc call shell setDnd off >/dev/null 2>&1 || true
            exit 0
            ;;
        dnd-toggle)
            quickshell ipc call shell setDnd toggle >/dev/null 2>&1 || true
            exit 0
            ;;
        panel)
            quickshell ipc call shell toggleControlCentre >/dev/null 2>&1 || true
            exit 0
            ;;
    esac
fi

case "$cmd" in
    start)
        if [[ "$backend" == "swaync" ]]; then
            systemctl --user stop mako.service >/dev/null 2>&1 || true
            pkill -x mako 2>/dev/null || true
            pkill -x swaync-client 2>/dev/null || true
            if ! pgrep -x swaync >/dev/null 2>&1; then
                systemctl --user start swaync.service >/dev/null 2>&1 || setsid -f swaync </dev/null >/dev/null 2>&1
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
            swaync_ctl -dn >/dev/null 2>&1 || true
        else
            makoctl mode -a do-not-disturb >/dev/null 2>&1 || true
        fi
        ;;
    dnd-off)
        if [[ "$backend" == "swaync" ]]; then
            swaync_ctl -df >/dev/null 2>&1 || true
        else
            makoctl mode -r do-not-disturb >/dev/null 2>&1 || true
        fi
        ;;
    dnd-toggle)
        if [[ "$backend" == "swaync" ]]; then
            dnd_state=$(swaync_ctl -D 2>/dev/null || echo "false")
            swaync_ctl -d >/dev/null 2>&1 || true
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
            swaync_ctl -t -sw >/dev/null 2>&1 || true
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

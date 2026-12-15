#!/usr/bin/env bash
# Helper for SwayNC Quick Action tiles (avoids /bin/sh -c "%s" quoting issues).
set -euo pipefail

state="${SWAYNC_TOGGLE_STATE:-false}"

case "${1:-}" in
    dnd-state)
        swaync-client -D 2>/dev/null || echo false
        ;;
    dnd)
        if [[ "$state" == "true" ]]; then
            setsid -f swaync-client -dn </dev/null >/dev/null 2>&1
        else
            setsid -f swaync-client -df </dev/null >/dev/null 2>&1
        fi
        ;;
    nightlight-state)
        if [[ -n "$(hyprshade current 2>/dev/null)" ]]; then
            echo true
        else
            echo false
        fi
        ;;
    nightlight)
        if [[ "$state" == "true" ]]; then
            hyprshade on blue-light-filter >/dev/null 2>&1
        else
            hyprshade off >/dev/null 2>&1
        fi
        ;;
    gamemode-state)
        if [[ "$(hyprctl repl 'return hl.get_config("animations.enabled")' 2>/dev/null)" == "false" ]]; then
            echo true
        else
            echo false
        fi
        ;;
    gamemode)
        if [[ "$state" == "true" ]]; then
            hyprctl eval '_G.hypr_manual_gamemode = true; _G.set_gamemode(true)' >/dev/null 2>&1
        else
            hyprctl eval '_G.hypr_manual_gamemode = false; _G.set_gamemode(false)' >/dev/null 2>&1
        fi
        ;;
    power-state)
        if [[ "$(powerprofilesctl get 2>/dev/null)" == "performance" ]]; then
            echo true
        else
            echo false
        fi
        ;;
    power)
        if [[ "$state" == "true" ]]; then
            powerprofilesctl set performance >/dev/null 2>&1
        else
            powerprofilesctl set power-saver >/dev/null 2>&1
        fi
        ;;
    bluetooth)
        setsid -f bash -c 'swaync-client -cp >/dev/null 2>&1; blueman-manager' </dev/null >/dev/null 2>&1
        ;;
    *)
        echo "Usage: $0 {dnd-state|dnd|nightlight-state|nightlight|gamemode-state|gamemode|power-state|power|bluetooth}" >&2
        exit 1
        ;;
esac

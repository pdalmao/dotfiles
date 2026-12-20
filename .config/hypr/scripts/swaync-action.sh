#!/usr/bin/env bash
# Helper for Quickshell Quick Action toggles (nightlight, gamemode, power profile).
set -euo pipefail

state="${SWAYNC_TOGGLE_STATE:-false}"

case "${1:-}" in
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
    *)
        echo "Usage: $0 {nightlight-state|nightlight|gamemode-state|gamemode|power-state|power}" >&2
        exit 1
        ;;
esac

#!/usr/bin/env bash
# -----------------------------------------------------
# Toggle Waybar On / Off
# -----------------------------------------------------

if [[ "$("$HOME/.config/hypr/scripts/shell-ctl.sh" backend 2>/dev/null || echo waybar)" == "quickshell" ]]; then
    if pgrep -x quickshell >/dev/null 2>&1; then
        pkill -x quickshell
    else
        "$HOME/.config/hypr/scripts/shell-ctl.sh" start &
    fi
elif pgrep -x waybar >/dev/null; then
    killall waybar
else
    "$HOME/.config/waybar/launch.sh" &
fi

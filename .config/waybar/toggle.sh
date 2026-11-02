#!/usr/bin/env bash
# -----------------------------------------------------
# Toggle Waybar On / Off
# -----------------------------------------------------

if pgrep -x waybar >/dev/null; then
    killall waybar
else
    "$HOME/.config/waybar/launch.sh" &
fi

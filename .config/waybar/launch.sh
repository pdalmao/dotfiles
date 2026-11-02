#!/usr/bin/env bash
# -----------------------------------------------------
# Launch Waybar
# -----------------------------------------------------

exec 200>/tmp/waybar-launch.lock
flock -n 200 || exit 0

killall waybar 2>/dev/null || true
pkill waybar 2>/dev/null || true
sleep 0.3

HYPRLAND_SIGNATURE=$(hyprctl instances -j | jq -r '.[0].instance')
HYPRLAND_INSTANCE_SIGNATURE="$HYPRLAND_SIGNATURE" waybar -c ~/.config/waybar/config -s ~/.config/waybar/style.css &

flock -u 200
exec 200>&-

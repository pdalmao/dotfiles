#!/usr/bin/env bash
# -----------------------------------------------------
# Launch Waybar
# -----------------------------------------------------

exec 200>/tmp/waybar-launch.lock
flock -n 200 || exit 0

killall waybar 2>/dev/null || true
pkill waybar 2>/dev/null || true
sleep 0.3

if [ -z "$HYPRLAND_INSTANCE_SIGNATURE" ]; then
    HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances -j 2>/dev/null | jq -r '.[0].instance // empty' 2>/dev/null)
fi

if [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ]; then
    setsid waybar -c ~/.config/waybar/config -s ~/.config/waybar/style.css </dev/null >/dev/null 2>&1 &
else
    setsid waybar -c ~/.config/waybar/config -s ~/.config/waybar/style.css </dev/null >/dev/null 2>&1 &
fi

flock -u 200
exec 200>&-

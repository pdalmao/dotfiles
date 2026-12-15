#!/usr/bin/env bash
# -----------------------------------------------------
# Launch Waybar
# -----------------------------------------------------

if [[ "${1:-}" != "--force" ]]; then
    if [[ "$("$HOME/.config/hypr/scripts/shell-ctl.sh" backend 2>/dev/null || echo waybar)" == "quickshell" ]] || pgrep -x quickshell >/dev/null 2>&1; then
        exit 0
    fi
fi

exec 200>/tmp/waybar-launch.lock
flock -n 200 || exit 0

killall waybar 2>/dev/null || true
pkill waybar 2>/dev/null || true
sleep 0.3

if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances -j 2>/dev/null | jq -r '.[0].instance // empty' 2>/dev/null)
    [ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] && export HYPRLAND_INSTANCE_SIGNATURE
fi

setsid waybar -c "$HOME/.config/waybar/config" -s "$HOME/.config/waybar/style.css" </dev/null >/dev/null 2>&1 &

flock -u 200
exec 200>&-

#!/usr/bin/env bash
for bat in /sys/class/power_supply/steelseries_headset_battery_*; do
    [ -e "$bat/capacity" ] || continue
    if [ -f "$bat/present" ] && [ "$(cat "$bat/present" 2>/dev/null)" = "0" ]; then
        exit 0
    fi
    cap=$(cat "$bat/capacity" 2>/dev/null)
    status=$(cat "$bat/status" 2>/dev/null)
    icon=""
    [ "$status" = "Charging" ] && icon=" "
    printf '{"text": "%s%% %s", "tooltip": "SteelSeries Arctis Nova 7: %s%% (%s)"}\n' "$cap" "$icon" "$cap" "$status"
    exit 0
done

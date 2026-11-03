#!/usr/bin/env bash
for bat in /sys/class/power_supply/steelseries_headset_battery_*; do
    [ -e "$bat/capacity" ] || continue
    status=$(cat "$bat/status" 2>/dev/null)
    cap=$(cat "$bat/capacity" 2>/dev/null)

    # If status is Unknown or missing, headset is turned off / standby
    if [ "$status" = "Unknown" ] || [ -z "$status" ]; then
        printf '{"text": " off", "tooltip": "SteelSeries Arctis Nova 7: Turned Off / Standby (last: %s%%)", "class": "offline"}\n' "$cap"
        exit 0
    fi

    if [ "$status" = "Charging" ]; then
        icon=""
    elif [ "$cap" -ge 85 ]; then
        icon=""
    elif [ "$cap" -ge 60 ]; then
        icon=""
    elif [ "$cap" -ge 35 ]; then
        icon=""
    elif [ "$cap" -ge 15 ]; then
        icon=""
    else
        icon=""
    fi

    printf '{"text": "%s%% %s", "tooltip": "SteelSeries Arctis Nova 7: %s%% (%s)"}\n' "$cap" "$icon" "$cap" "$status"
    exit 0
done

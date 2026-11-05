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
        class="charging"
    elif [ "$cap" -ge 80 ]; then
        icon=""
        class="full"
    elif [ "$cap" -ge 60 ]; then
        icon=""
        class="good"
    elif [ "$cap" -ge 40 ]; then
        icon=""
        class="medium"
    elif [ "$cap" -ge 15 ]; then
        icon=""
        class="low"
    else
        icon=""
        class="critical"
    fi

    printf '{"text": " %s", "tooltip": "SteelSeries Arctis Nova 7: %s%% (%s)", "class": "%s"}\n' "$icon" "$cap" "$status" "$class"
    exit 0
done

# Fallback if no device node found
printf '{"text": " off", "tooltip": "SteelSeries Arctis Nova 7: Disconnected", "class": "offline"}\n'

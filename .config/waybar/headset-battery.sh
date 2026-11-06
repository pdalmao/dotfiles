#!/usr/bin/env bash
for bat in /sys/class/power_supply/steelseries_headset_battery_*; do
    [ -e "$bat/capacity" ] || continue
    status=$(cat "$bat/status" 2>/dev/null)
    cap=$(cat "$bat/capacity" 2>/dev/null)

    # State 4: Off / Standby / Disconnected
    if [ "$status" = "Unknown" ] || [ -z "$status" ]; then
        printf '{"text": " off", "tooltip": "SteelSeries Arctis Nova 7: Turned Off / Standby (last: %s%%)", "class": "offline"}\n' "$cap"
        exit 0
    fi

    # Charging state
    if [ "$status" = "Charging" ]; then
        icon=""
        class="charging"
    # State 1: Full (100% - 75%) -> Green
    elif [ "$cap" -ge 75 ]; then
        icon=""
        class="full"
    # State 2: Medium (74% - 25%) -> Yellow
    elif [ "$cap" -ge 25 ]; then
        icon=""
        class="medium"
    # State 3: Low (24% - 0%) -> Red
    else
        icon=""
        class="low"
    fi

    printf '{"text": " %s", "tooltip": "SteelSeries Arctis Nova 7: %s%% (%s)", "class": "%s"}\n' "$icon" "$cap" "$status" "$class"
    exit 0
done

# Fallback if no device node found (State 4: Off)
printf '{"text": " off", "tooltip": "SteelSeries Arctis Nova 7: Disconnected", "class": "offline"}\n'

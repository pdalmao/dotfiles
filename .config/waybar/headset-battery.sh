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

    # Determine capacity tier (State 1: 100-76%, State 2: 75-26%, State 3: 25-0%)
    if [ "$cap" -gt 75 ]; then
        tier_icon=""
        tier_class="full"
    elif [ "$cap" -gt 25 ]; then
        tier_icon=""
        tier_class="medium"
    else
        tier_icon=""
        tier_class="low"
    fi

    # When charging: show bolt icon alongside the current capacity and percentage so you know when to unplug
    if [ "$status" = "Charging" ]; then
        text="  ${cap}%"
        class="charging"
        tooltip="SteelSeries Arctis Nova 7: Charging (${cap}% - ${tier_class})"
    else
        text=" ${tier_icon}"
        class="${tier_class}"
        tooltip="SteelSeries Arctis Nova 7: ${cap}% (${status})"
    fi

    printf '{"text": "%s", "tooltip": "%s", "class": "%s"}\n' "$text" "$tooltip" "$class"
    exit 0
done

# Fallback if no device node found (State 4: Off)
printf '{"text": " off", "tooltip": "SteelSeries Arctis Nova 7: Disconnected", "class": "offline"}\n'

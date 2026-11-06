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

    # Determine capacity tier icons & classifications:
    # State 1: Full (100% - 76%)   ->  (Green)
    # State 2: Medium (75% - 26%) ->  (Yellow)
    # State 3: Low (25% - 0%)     ->  (Red - 1-bar low battery, not empty)
    if [ "$cap" -gt 75 ]; then
        tier_icon=""
        tier_class="full"
    elif [ "$cap" -gt 25 ]; then
        tier_icon=""
        tier_class="medium"
    else
        tier_icon=""
        tier_class="low"
    fi

    # When charging:
    # - Displays lightning charging bolt + battery tier icon without percentage readout (e.g. "  " or "  ")
    # - Turns green ("charging-full") when it reaches the "full" threshold (>75%) so you know when to unplug
    # - Stays blue ("charging") while in medium/low states
    if [ "$status" = "Charging" ]; then
        text="  ${tier_icon}"
        if [ "$cap" -gt 75 ]; then
            class="charging-full"
            tooltip="SteelSeries Arctis Nova 7: Fully Charged (${cap}%) - Ready to unplug!"
        else
            class="charging"
            tooltip="SteelSeries Arctis Nova 7: Charging (${cap}% - ${tier_class})"
        fi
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

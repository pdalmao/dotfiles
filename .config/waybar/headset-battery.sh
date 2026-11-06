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
    # 100%: Full   ->  (4 bars - Green)
    #  75%: High   ->  (3 bars - Green)
    #  50%: Medium ->  (2 bars - Yellow - middle)
    #  25%: Low    ->  (1 bar  - Red)
    #   0%: Empty  ->  (0 bars - Red)
    if [ "$cap" -ge 90 ]; then
        tier_icon=""
        tier_class="full"
    elif [ "$cap" -ge 70 ]; then
        tier_icon=""
        tier_class="high"
    elif [ "$cap" -ge 45 ]; then
        tier_icon=""
        tier_class="medium"
    elif [ "$cap" -ge 15 ]; then
        tier_icon=""
        tier_class="low"
    else
        tier_icon=""
        tier_class="low"
    fi

    # When charging:
    # - Displays progressive battery tier icon (filling up from 1 to 4 bars) + lightning bolt
    # - Turns green ("charging-full") when it reaches 100% so you know when to unplug
    # - Stays blue ("charging") while progressing through lower tiers
    if [ "$status" = "Charging" ]; then
        text=" ${tier_icon} "
        if [ "$cap" -ge 90 ]; then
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

#!/usr/bin/env bash
NOTIFY_FLAG="${XDG_RUNTIME_DIR:-/tmp}/headset_battery_notified_full"

for bat in /sys/class/power_supply/steelseries_headset_battery_*; do
    [ -e "$bat/capacity" ] || continue
    status=$(cat "$bat/status" 2>/dev/null)
    cap=$(cat "$bat/capacity" 2>/dev/null)

    # State 4: Off / Standby / Disconnected
    if [ "$status" = "Unknown" ] || [ -z "$status" ]; then
        rm -f "$NOTIFY_FLAG" 2>/dev/null
        printf '{"text": " off", "tooltip": "SteelSeries Arctis Nova 7: Turned Off / Standby (last: %s%%)", "class": "offline"}\n' "$cap"
        exit 0
    fi

    # Determine capacity tier icons & classifications (aligned with SteelSeries Power Button LEDs):
    # Green  (100-50%): 100% ->  (4 bars), 75% ->  (3 bars), 50% ->  (2 bars)
    # Yellow  (49-20%):  25% ->  (1 bar)
    # Red      (19-1%):   0% ->  (0 bars while still powered on)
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
        tier_class="critical"
    fi

    # When charging:
    # - Displays progressive battery tier icon (filling up from 1 to 4 bars) + lightning bolt
    # - Turns green ("charging-full") when it reaches 100% so you know when to unplug
    # - Dispatches a desktop notification once upon hitting full charge
    # When discharging:
    # - Retains an empty space where the lightning bolt goes so bar elements don't shift
    if [ "$status" = "Charging" ] || [ "$status" = "Full" ]; then
        text=" ${tier_icon} "
        if [ "$status" = "Full" ] || [ "$cap" -ge 90 ]; then
            class="charging-full"
            tooltip="SteelSeries Arctis Nova 7: Fully Charged (${cap}%) - Ready to unplug!"
            if [ ! -f "$NOTIFY_FLAG" ]; then
                touch "$NOTIFY_FLAG" 2>/dev/null
                notify-send -u normal -a "SteelSeries Arctis Nova 7" -i audio-headset \
                    "Headset Fully Charged" \
                    "Battery reached 100% — ready to unplug!" 2>/dev/null &
            fi
        else
            class="charging"
            tooltip="SteelSeries Arctis Nova 7: Charging (${cap}% - ${tier_class})"
            rm -f "$NOTIFY_FLAG" 2>/dev/null
        fi
    else
        text=" ${tier_icon} "$'\u00a0'
        class="${tier_class}"
        tooltip="SteelSeries Arctis Nova 7: ${cap}% (${status})"
        rm -f "$NOTIFY_FLAG" 2>/dev/null
    fi

    printf '{"text": "%s", "tooltip": "%s", "class": "%s"}\n' "$text" "$tooltip" "$class"
    exit 0
done

# Fallback if no device node found (State 4: Off)
rm -f "$NOTIFY_FLAG" 2>/dev/null
printf '{"text": " off", "tooltip": "SteelSeries Arctis Nova 7: Disconnected", "class": "offline"}\n'

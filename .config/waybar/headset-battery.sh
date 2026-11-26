#!/usr/bin/env bash
NOTIFY_FLAG="${XDG_RUNTIME_DIR:-/tmp}/headset_battery_notified_full"

for bat in /sys/class/power_supply/steelseries_headset_battery_*; do
    [[ -r "$bat/capacity" ]] || continue
    status=""
    cap=""
    [[ -r "$bat/status" ]] && IFS= read -r status < "$bat/status"
    IFS= read -r cap < "$bat/capacity"

    # State 4: Off / Standby / Disconnected
    if [[ "$status" == "Unknown" || -z "$status" || -z "$cap" ]]; then
        rm -f "$NOTIFY_FLAG" 2>/dev/null
        printf '{"text": " off", "tooltip": "SteelSeries Arctis Nova 7: Turned Off / Standby (last: %s%%)", "class": "offline"}\n' "${cap:-0}"
        exit 0
    fi

    # Capacity tier icons & classifications (aligned with SteelSeries Power Button LEDs)
    if (( cap >= 90 )); then
        tier_icon=""
        tier_class="full"
    elif (( cap >= 70 )); then
        tier_icon=""
        tier_class="high"
    elif (( cap >= 45 )); then
        tier_icon=""
        tier_class="medium"
    elif (( cap >= 15 )); then
        tier_icon=""
        tier_class="low"
    else
        tier_icon=""
        tier_class="critical"
    fi

    if [[ "$status" == "Charging" || "$status" == "Full" ]]; then
        text=" "
        if [[ "$status" == "Full" ]] || (( cap >= 90 )); then
            class="charging-full"
            tooltip="SteelSeries Arctis Nova 7: Fully Charged (${cap}%) - Ready to unplug!"
            if [[ ! -f "$NOTIFY_FLAG" ]]; then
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
        text=" ${tier_icon}"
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

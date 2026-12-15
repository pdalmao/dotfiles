#!/usr/bin/env bash
#  _   _                      _               _
# | | | |_   _ _ __  _ __ ___| |__   __ _  __| | ___
# | |_| | | | | '_ \| '__/ __| '_ \ / _` |/ _` |/ _ \
# |  _  | |_| | |_) | |  \__ \ | | | (_| | (_| |  __/
# |_| |_|\__, | .__/|_|  |___/_| |_|\__,_|\__,_|\___|
#        |___/|_|
#

# Remove legacy shaders folder
if [[ -d "$HOME/.config/hypr/shaders" ]]; then
    rm -rf "$HOME/.config/hypr/shaders"
fi

if [[ "${1:-}" == "off-daylight" ]]; then
    if [[ "$(hyprshade current 2>/dev/null)" == "blue-light-filter" ]]; then
        hyprshade off >/dev/null 2>&1 || true
    fi
    exit 0
fi

if [[ "${1:-}" == "wake" ]]; then
    hour="${HYPRSHADE_WAKE_HOUR:-$(date +%H)}"
    hour=$((10#$hour))
    if (( hour >= 1 && hour < 8 )); then
        sleep "${HYPRSHADE_WAKE_DELAY:-1}"
        hyprshade on blue-light-filter >/dev/null 2>&1 || true
    elif (( hour >= 8 )); then
        sleep "${HYPRSHADE_WAKE_DELAY:-1}"
        if [[ "$(hyprshade current 2>/dev/null)" == "blue-light-filter" ]]; then
            hyprshade off >/dev/null 2>&1 || true
        fi
    fi
    exit 0
fi

if [[ "${1:-}" == "rofi" ]]; then
    options="$(hyprshade ls | sed 's/^[ *]*//')"
    choice=$(printf '%s\noff\n' "$options" | rofi -dmenu -replace -config "$HOME/.config/rofi/config-hyprshade.rasi" -i -no-show-icons -l 4 -width 30 -p "Hyprshade")
    if [[ -n "$choice" ]]; then
        mkdir -p "$HOME/.cache/hyprland-dotfiles"
        printf 'hyprshade_filter="%s"\n' "$choice" > "$HOME/.cache/hyprland-dotfiles/hyprshade.sh"
        if [[ "$choice" == "off" ]]; then
            hyprshade off
            notify-send "Hyprshade deactivated"
            echo ":: hyprshade turned off"
        else
            notify-send "Changing Hyprshade to $choice" "Toggle shader with SUPER+SHIFT+H"
        fi
    fi
else
    hyprshade_filter="blue-light-filter"
    if [[ -f "$HOME/.cache/hyprland-dotfiles/hyprshade.sh" ]]; then
        # shellcheck source=/dev/null
        source "$HOME/.cache/hyprland-dotfiles/hyprshade.sh"
    fi

    if [[ "$hyprshade_filter" != "off" ]]; then
        current_shader="$(hyprshade current)"
        if [[ -z "$current_shader" ]]; then
            echo ":: hyprshade is not running"
            hyprshade on "$hyprshade_filter"
            current_shader="$(hyprshade current)"
            notify-send "Hyprshade activated" "with $current_shader"
            echo ":: hyprshade started with $current_shader"
        else
            notify-send "Hyprshade deactivated"
            echo ":: Current hyprshade $current_shader"
            echo ":: Switching hyprshade off"
            hyprshade off
        fi
    else
        hyprshade off
        echo ":: hyprshade turned off"
    fi
fi

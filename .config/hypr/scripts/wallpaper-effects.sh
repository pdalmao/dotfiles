#!/usr/bin/env bash
# __        ______    _____  __  __           _
# \ \      / /  _ \  | ____|/ _|/ _| ___  ___| |_ ___
#  \ \ /\ / /| |_) | |  _| | |_| |_ / _ \/ __| __/ __|
#   \ V  V / |  __/  | |___|  _|  _|  __/ (__| |_\__ \
#    \_/\_/  |_|     |_____|_| |_|  \___|\___|\__|___/
#

cache_folder="$HOME/.cache/hyprland-dotfiles"
cache_file="$cache_folder/current_wallpaper"
mkdir -p "$cache_folder"

if [[ "${1:-}" == "reload" ]]; then
    if [[ -f "$cache_file" ]]; then
        IFS= read -r current_wp < "$cache_file"
        [[ -n "$current_wp" ]] && waypaper --wallpaper "$current_wp"
    fi
else
    options="$(ls -1 "$HOME/.config/hypr/effects/wallpaper/")"
    choice=$(printf '%s\noff\n' "$options" | rofi -dmenu -replace -config "$HOME/.config/rofi/config-themes.rasi" -i -no-show-icons -l 5 -width 30 -p "Wallpaper Effect")
    if [[ -n "$choice" ]]; then
        printf '%s\n' "$choice" > "$cache_folder/wallpaper-effect"
        notify-send "Changing Wallpaper Effect to" "$choice"
        if [[ -f "$cache_file" ]]; then
            IFS= read -r current_wp < "$cache_file"
            [[ -n "$current_wp" ]] && waypaper --wallpaper "$current_wp"
        fi
    fi
fi

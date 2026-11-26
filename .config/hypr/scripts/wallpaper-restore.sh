#!/usr/bin/env bash
#                _ _
# __      ____ _| | |_ __   __ _ _ __   ___ _ __
# \ \ /\ / / _` | | | '_ \ / _` | '_ \ / _ \ '__|
#  \ V  V / (_| | | | |_) | (_| | |_) |  __/ |
#   \_/\_/ \__,_|_|_| .__/ \__,_| .__/ \___|_|
#                   |_|         |_|
#
# -----------------------------------------------------
# Restore last wallpaper
# -----------------------------------------------------

cache_folder="$HOME/.cache/hyprland-dotfiles"
defaultwallpaper="$HOME/.config/hypr/assets/default.jpg"
cachefile="$cache_folder/current_wallpaper"

if [[ -f "$cachefile" ]]; then
    sed -i "s|~|$HOME|g" "$cachefile"
    IFS= read -r wallpaper < "$cachefile"
    if [[ -n "$wallpaper" && -f "$wallpaper" ]]; then
        echo ":: Wallpaper $wallpaper exists"
    else
        echo ":: Wallpaper $wallpaper does not exist. Using default."
        wallpaper="$defaultwallpaper"
    fi
else
    echo ":: $cachefile does not exist. Using default wallpaper."
    wallpaper="$defaultwallpaper"
fi

echo ":: Setting wallpaper with source image $wallpaper"
waypaper --wallpaper "$wallpaper"

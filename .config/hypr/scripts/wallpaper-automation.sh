#!/usr/bin/env bash
#     _         _         __        ______
#    / \  _   _| |_ ___   \ \      / /  _ \
#   / _ \| | | | __/ _ \   \ \ /\ / /| |_) |
#  / ___ \ |_| | || (_) |   \ V  V / |  __/
# /_/   \_\__,_|\__\___/     \_/\_/  |_|
#

cache_folder="$HOME/.cache/hyprland-dotfiles"
pid_file="$cache_folder/wallpaper-automation"
mkdir -p "$cache_folder"
sec=60

if [[ ! -f "$pid_file" ]]; then
    printf '%s\n' "$$" > "$pid_file"
    echo ":: Start wallpaper automation script (PID $$)"
    notify-send "Wallpaper automation process started" "Wallpaper will be changed every $sec seconds."
    while [[ -f "$pid_file" ]]; do
        waypaper --random
        echo ":: Next wallpaper in $sec seconds..."
        sleep "$sec"
    done
else
    IFS= read -r wp < "$pid_file" || true
    rm -f "$pid_file"
    if [[ -n "${wp:-}" && "$wp" != "$$" ]]; then
        kill "$wp" 2>/dev/null || true
    fi
    notify-send "Wallpaper automation process stopped."
    echo ":: Wallpaper automation script process ${wp:-unknown} stopped"
fi

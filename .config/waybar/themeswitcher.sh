#!/usr/bin/env bash
# -----------------------------------------------------
# Standalone Waybar Theme Switcher
# -----------------------------------------------------

themes_path="$HOME/.config/waybar/themes"
listThemes=()
listNames=""

sleep 0.2
options=$(find "$themes_path" -maxdepth 2 -type d)
for value in $options; do
    if [ "$value" != "$themes_path/assets" ] && [ "$value" != "$themes_path" ]; then
        if [ "$(find "$value" -maxdepth 1 -type d | wc -l)" = 1 ]; then
            result=$(echo "$value" | sed "s#$themes_path/#/#g")
            listThemes+=("$result")
            if [ -f "$themes_path$result/config.sh" ]; then
                source "$themes_path$result/config.sh"
                listNames+="$theme_name\n"
            else
                listNames+="$result\n"
            fi
        fi
    fi
done

listNames=${listNames::-2}
choice=$(echo -e "$listNames" | rofi -dmenu -replace -i -config ~/.config/rofi/config-themes.rasi -no-show-icons -width 30 -p "Themes" -format i)

if [ -n "$choice" ]; then
    selected_dir="$themes_path${listThemes[$choice]}"
    cp -f "$selected_dir/config" "$HOME/.config/waybar/config"
    cp -f "$selected_dir/style.css" "$HOME/.config/waybar/style.css"
    ~/.config/waybar/launch.sh
fi

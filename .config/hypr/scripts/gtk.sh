#!/usr/bin/env bash
#   _____________ __
#  / ___/_  __/ //_/
# / (_ / / / / ,<
# \___/ /_/ /_/|_|
#
# Source: https://github.com/swaywm/sway/wiki/GTK-3-settings-on-Wayland

config="$HOME/.config/gtk-3.0/settings.ini"
[[ -f "$config" ]] || exit 1

gnome_schema="org.gnome.desktop.interface"
gtk_theme=""
icon_theme=""
cursor_theme=""
cursor_size=""
font_name=""
prefer_dark_theme=""
terminal="kitty"

while IFS='=' read -r raw_key raw_val; do
    key="${raw_key//[[:space:]]/}"
    val="${raw_val#"${raw_val%%[![:space:]]*}"}"
    val="${val%"${val##*[![:space:]]}"}"
    case "$key" in
        gtk-theme-name) gtk_theme="$val" ;;
        gtk-icon-theme-name) icon_theme="$val" ;;
        gtk-cursor-theme-name) cursor_theme="$val" ;;
        gtk-cursor-theme-size) cursor_size="$val" ;;
        gtk-font-name) font_name="$val" ;;
        gtk-application-prefer-dark-theme) prefer_dark_theme="$val" ;;
    esac
done < "$config"

if [[ "$prefer_dark_theme" == "0" || "$prefer_dark_theme" == "false" ]]; then
    prefer_dark_theme_value="prefer-light"
else
    prefer_dark_theme_value="prefer-dark"
fi

echo "GTK-Theme: $gtk_theme"
echo "Icon Theme: $icon_theme"
echo "Cursor Theme: $cursor_theme"
echo "Cursor Size: $cursor_size"
echo "Colour Theme: $prefer_dark_theme_value"
echo "Font Name: $font_name"
echo "Terminal: $terminal"

[[ -n "$gtk_theme" ]] && gsettings set "$gnome_schema" gtk-theme "$gtk_theme"
[[ -n "$icon_theme" ]] && gsettings set "$gnome_schema" icon-theme "$icon_theme"
[[ -n "$cursor_theme" ]] && gsettings set "$gnome_schema" cursor-theme "$cursor_theme"
[[ -n "$font_name" ]] && gsettings set "$gnome_schema" font-name "$font_name"
gsettings set "$gnome_schema" color-scheme "$prefer_dark_theme_value"

if [[ -n "$cursor_theme" && -n "$cursor_size" ]]; then
    hyprctl setcursor "$cursor_theme" "$cursor_size" >/dev/null 2>&1 || true
fi

gsettings set com.github.stunkymonkey.nautilus-open-any-terminal terminal "$terminal" 2>/dev/null || true
gsettings set com.github.stunkymonkey.nautilus-open-any-terminal use-generic-terminal-name "true" 2>/dev/null || true
gsettings set com.github.stunkymonkey.nautilus-open-any-terminal keybindings "<Ctrl><Alt>t" 2>/dev/null || true

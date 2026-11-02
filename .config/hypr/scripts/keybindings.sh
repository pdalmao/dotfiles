#!/usr/bin/env bash
# -----------------------------------------------------
# Show Keybindings from ~/.config/hypr/conf/keybinding.lua
# -----------------------------------------------------

config_file="$HOME/.config/hypr/conf/keybinding.lua"

keybinds=$(awk '
    /^hl\.bind\(/ {
        line = $0
        sub(/^hl\.bind\(/, "", line)
        sub(/\)$/, "", line)
        gsub(/mainMod \.\. " \+ "/, "SUPER + ", line)
        gsub(/mainMod \.\. "\+"/, "SUPER + ", line)
        gsub(/" \.\. /, "", line)
        gsub(/^"/, "", line)
        split(line, parts, /", /)
        key = parts[1]
        cmd = parts[2]
        gsub(/^hl\.dsp\.exec_cmd\("/, "", cmd)
        gsub(/^hl\.dsp\./, "", cmd)
        gsub(/"\).*$/, "", cmd)
        print key "\r" cmd
    }
' "$config_file")

sleep 0.2
rofi -dmenu -i -markup -eh 2 -replace -p "Keybinds" -config ~/.config/rofi/config-compact.rasi <<<"$keybinds"

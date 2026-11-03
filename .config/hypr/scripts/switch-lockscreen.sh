#!/usr/bin/env bash
# -----------------------------------------------------
# Switch hyprlock theme (A / B)
# -----------------------------------------------------

DIR="$HOME/.config/hypr/hyprlock-themes"
THEME="${1:-}"

case "$THEME" in
    a|A|card)
        cp -f "$DIR/theme-a-card.conf" "$HOME/.config/hypr/hyprlock.conf"
        notify-send -t 2000 "Hyprlock" "Active Theme: Theme A (Frosted Glass Card)"
        echo "Switched to Theme A (Frosted Glass Card)"
        ;;
    b|B|minimal)
        cp -f "$DIR/theme-b-minimal.conf" "$HOME/.config/hypr/hyprlock.conf"
        notify-send -t 2000 "Hyprlock" "Active Theme: Theme B (Nordic Minimalist)"
        echo "Switched to Theme B (Nordic Minimalist)"
        ;;
    toggle|t)
        if cmp -s "$HOME/.config/hypr/hyprlock.conf" "$DIR/theme-a-card.conf"; then
            cp -f "$DIR/theme-b-minimal.conf" "$HOME/.config/hypr/hyprlock.conf"
            notify-send -t 2000 "Hyprlock" "Switched to Theme B (Nordic Minimalist)"
            echo "Switched to Theme B"
        else
            cp -f "$DIR/theme-a-card.conf" "$HOME/.config/hypr/hyprlock.conf"
            notify-send -t 2000 "Hyprlock" "Switched to Theme A (Frosted Glass Card)"
            echo "Switched to Theme A"
        fi
        ;;
    *)
        echo "Usage: $0 [a|b|toggle]"
        exit 1
        ;;
esac

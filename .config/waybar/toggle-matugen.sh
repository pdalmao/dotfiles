#!/usr/bin/env bash
# -----------------------------------------------------
# Toggle Waybar Theme: Matugen Dynamic <-> Classic OneDark/Static
# -----------------------------------------------------

WAYBAR_DIR="$HOME/.config/waybar"
STYLE="$WAYBAR_DIR/style.css"
STATIC_BACKUP="$WAYBAR_DIR/style.css.backup"
MATUGEN_STYLE="$WAYBAR_DIR/style.css.matugen"

case "${1:-toggle}" in
    matugen|m|on)
        if [ -f "$MATUGEN_STYLE" ]; then
            cp -f "$MATUGEN_STYLE" "$STYLE"
            notify-send -t 2000 "Waybar" "Switched to Matugen dynamic theme"
            "$WAYBAR_DIR/launch.sh"
        fi
        ;;
    classic|static|off|rollback)
        if [ -f "$STATIC_BACKUP" ]; then
            cp -f "$STATIC_BACKUP" "$STYLE"
            notify-send -t 2000 "Waybar" "Rolled back to Classic static theme"
            "$WAYBAR_DIR/launch.sh"
        fi
        ;;
    toggle|t)
        if grep -q "colors.css" "$STYLE" 2>/dev/null; then
            # Currently Matugen, rollback to static
            if [ -f "$STATIC_BACKUP" ]; then
                cp -f "$STATIC_BACKUP" "$STYLE"
                notify-send -t 2000 "Waybar" "Rolled back to Classic static theme"
                "$WAYBAR_DIR/launch.sh"
            fi
        else
            # Currently static, switch to Matugen
            if [ -f "$MATUGEN_STYLE" ]; then
                cp -f "$MATUGEN_STYLE" "$STYLE"
                notify-send -t 2000 "Waybar" "Switched to Matugen dynamic theme"
                "$WAYBAR_DIR/launch.sh"
            fi
        fi
        ;;
    *)
        echo "Usage: $0 [matugen|classic|toggle]"
        exit 1
        ;;
esac

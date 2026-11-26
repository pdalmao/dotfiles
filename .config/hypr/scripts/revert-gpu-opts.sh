#!/usr/bin/env bash
# -----------------------------------------------------
# Toggle / Revert GPU Optimisations (#2 Hardware Cursor & #3 Direct Scanout)
# Usage:
#   revert-gpu-opts           -> Toggle both #2 and #3 between Optimised and Reverted
#   revert-gpu-opts --revert  -> Revert both #2 (software cursor) and #3 (direct scanout off)
#   revert-gpu-opts --enable  -> Enable both #2 (hardware cursor) and #3 (direct scanout auto)
#   revert-gpu-opts --cursor  -> Toggle only #2 (Hardware Cursor)
#   revert-gpu-opts --scanout -> Toggle only #3 (Direct Scanout)
# -----------------------------------------------------

CURSOR_FILE="$HOME/.config/hypr/conf/cursor.lua"
MISC_FILE="$HOME/.config/hypr/conf/misc.lua"

revert_cursor() {
    sed -i 's/no_hardware_cursors  = false,/no_hardware_cursors  = true,/' "$CURSOR_FILE"
    echo ":: [#2 Cursor] Reverted to software cursor (no_hardware_cursors = true)"
}

enable_cursor() {
    sed -i 's/no_hardware_cursors  = true,/no_hardware_cursors  = false,/' "$CURSOR_FILE"
    echo ":: [#2 Cursor] Enabled hardware cursor (no_hardware_cursors = false)"
}

revert_scanout() {
    sed -i 's/direct_scanout = 2,/direct_scanout = false,/' "$MISC_FILE"
    echo ":: [#3 Scanout] Reverted direct scanout (direct_scanout = false)"
}

enable_scanout() {
    sed -i 's/direct_scanout = false,/direct_scanout = 2,/' "$MISC_FILE"
    echo ":: [#3 Scanout] Enabled direct scanout for games (direct_scanout = 2)"
}

case "${1:-toggle}" in
    --revert)
        revert_cursor
        revert_scanout
        ;;
    --enable)
        enable_cursor
        enable_scanout
        ;;
    --cursor)
        if grep -q "no_hardware_cursors  = false," "$CURSOR_FILE"; then
            revert_cursor
        else
            enable_cursor
        fi
        ;;
    --scanout)
        if grep -q "direct_scanout = 2," "$MISC_FILE"; then
            revert_scanout
        else
            enable_scanout
        fi
        ;;
    *)
        if grep -q "no_hardware_cursors  = false," "$CURSOR_FILE"; then
            revert_cursor
            revert_scanout
        else
            enable_cursor
            enable_scanout
        fi
        ;;
esac

hyprctl reload

#!/usr/bin/env bash
# =============================================================================
# Emoji Picker (rofi-emoji)
# =============================================================================

# Toggle off if rofi is already open
if pgrep -x "rofi" >/dev/null; then
    pkill -x rofi
    exit 0
fi

# Use direct insertion + clipboard copy if wtype is installed; otherwise copy to clipboard
if command -v wtype >/dev/null 2>&1; then
    EMOJI_MODE="insert"
else
    EMOJI_MODE="copy"
fi

rofi -modi emoji \
    -show emoji \
    -emoji-mode "$EMOJI_MODE" \
    -emoji-format '{emoji}  {name} <span size="small" alpha="65%">({keywords})</span>' \
    -replace \
    -i \
    -config ~/.config/rofi/config-emoji.rasi

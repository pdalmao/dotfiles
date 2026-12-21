#!/usr/bin/env bash
# Lock screen wrapper for Hyprlock.
# Keeps DP-2 powered off while locked (and restores DPMS settings + monitors on unlock).
set -euo pipefail

LOCK_FLAG="${XDG_RUNTIME_DIR:-/tmp}/hyprlock-active"
SCREEN_OFF_FLAG="${XDG_RUNTIME_DIR:-/tmp}/hypridle-screen-off"

if pidof hyprlock >/dev/null 2>&1; then
    exit 0
fi

cleanup() {
    rm -f "$LOCK_FLAG" 2>/dev/null || true
    hyprctl eval 'hl.config({ misc = { mouse_move_enables_dpms = true, key_press_enables_dpms = true } }); hl.dispatch(hl.dsp.dpms({ action = "on" }))' >/dev/null 2>&1 || true
}
trap cleanup EXIT

touch "$LOCK_FLAG"

# Prevent typing/mouse movement on the lock screen from automatically waking DP-2
hyprctl eval 'hl.config({ misc = { mouse_move_enables_dpms = false, key_press_enables_dpms = false } })' >/dev/null 2>&1 || true

# If locking directly from an active desktop, turn DP-2 off while keeping DP-1 on
if [[ ! -f "$SCREEN_OFF_FLAG" ]]; then
    hyprctl eval 'hl.dispatch(hl.dsp.dpms({ action = "off", monitor = "DP-2" }))' >/dev/null 2>&1 || true
fi

hyprlock || true

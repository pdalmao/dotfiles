#!/usr/bin/env bash
# Reversible desktop shell switcher: Waybar + SwayNC <-> Quickshell.
set -euo pipefail

FEATURES_FILE="$HOME/.config/hypr/conf/features.lua"
QS_CONFIG="$HOME/.config/quickshell/shell.qml"
QS_LOG="/tmp/quickshell.log"

desired_backend="waybar"
if [[ -f "$FEATURES_FILE" ]]; then
    parsed=$(sed -n 's/^[[:space:]]*shell[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$FEATURES_FILE" | head -n1)
    [[ -n "$parsed" ]] && desired_backend="$parsed"
fi

active_backend() {
    if [[ "$desired_backend" == "quickshell" ]] && command -v quickshell >/dev/null 2>&1 && [[ -f "$QS_CONFIG" ]]; then
        echo "quickshell"
    else
        echo "waybar"
    fi
}

stop_waybar_stack() {
    pkill -x waybar >/dev/null 2>&1 || true
    pkill -x swaync >/dev/null 2>&1 || true
    pkill -x mako >/dev/null 2>&1 || true
    pkill -x wlogout >/dev/null 2>&1 || true
    sleep 0.2
}

stop_quickshell() {
    pkill -x quickshell >/dev/null 2>&1 || true
    sleep 0.2
}

start_waybar_stack() {
    stop_quickshell
    setsid -f "$HOME/.config/waybar/launch.sh" --force </dev/null >/dev/null 2>&1
    setsid -f "$HOME/.config/hypr/scripts/notify-ctl.sh" start </dev/null >/dev/null 2>&1
}

start_quickshell() {
    if ! command -v quickshell >/dev/null 2>&1; then
        echo "Error: 'quickshell' is not installed. Run: sudo pacman -S quickshell" >&2
        if ! pgrep -x waybar >/dev/null 2>&1; then
            start_waybar_stack
        fi
        return 1
    fi
    if [[ ! -f "$QS_CONFIG" ]]; then
        echo "Error: Missing Quickshell config at $QS_CONFIG" >&2
        return 1
    fi

    stop_quickshell
    stop_waybar_stack

    setsid -f quickshell -p "$QS_CONFIG" </dev/null >"$QS_LOG" 2>&1

    local alive=0
    for _ in $(seq 1 12); do
        sleep 0.25
        if pgrep -x quickshell >/dev/null 2>&1; then
            alive=1
        else
            alive=0
            break
        fi
    done

    if [[ "$alive" -ne 1 ]]; then
        echo "Quickshell exited unexpectedly; reverting cleanly to Waybar + SwayNC." >&2
        tail -n 20 "$QS_LOG" >&2 || true
        start_waybar_stack
        sleep 0.6
        command -v notify-send >/dev/null 2>&1 && notify-send -u critical "Quickshell preview failed" "Reverted to Waybar + SwayNC. See $QS_LOG"
        return 1
    fi

    return 0
}

cmd="${1:-start}"

case "$cmd" in
    start)
        if [[ "$(active_backend)" == "quickshell" ]]; then
            start_quickshell
        else
            start_waybar_stack
        fi
        ;;
    stop)
        stop_quickshell
        stop_waybar_stack
        ;;
    preview)
        echo "Starting temporary Quickshell preview (features.lua remains '$desired_backend')..."
        if start_quickshell; then
            echo "Quickshell preview running. Revert anytime with: $0 revert"
        fi
        ;;
    revert)
        echo "Reverting to Waybar + SwayNC..."
        start_waybar_stack
        ;;
    backend)
        active_backend
        ;;
    status)
        echo "Configured shell (features.lua): $desired_backend"
        echo "Active backend: $(active_backend)"
        if pgrep -x quickshell >/dev/null 2>&1; then
            echo "Running process: quickshell"
        fi
        if pgrep -x waybar >/dev/null 2>&1; then
            echo "Running process: waybar"
        fi
        if pgrep -x swaync >/dev/null 2>&1; then
            echo "Running process: swaync"
        fi
        ;;
    *)
        echo "Usage: $0 {start|stop|preview|revert|backend|status}" >&2
        exit 1
        ;;
esac

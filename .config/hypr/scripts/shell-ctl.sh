#!/usr/bin/env bash
# Quickshell desktop shell lifecycle controller.
set -euo pipefail

QS_CONFIG="$HOME/.config/quickshell/shell.qml"
QS_LOG="/tmp/quickshell.log"

stop_quickshell() {
    pkill -x quickshell >/dev/null 2>&1 || true
    sleep 0.2
}

start_quickshell() {
    if ! command -v quickshell >/dev/null 2>&1; then
        echo "Error: 'quickshell' is not installed. Run: sudo pacman -S quickshell" >&2
        return 1
    fi
    if [[ ! -f "$QS_CONFIG" ]]; then
        echo "Error: Missing Quickshell config at $QS_CONFIG" >&2
        return 1
    fi

    stop_quickshell
    setsid -f quickshell -p "$QS_CONFIG" </dev/null >"$QS_LOG" 2>&1

    for _ in $(seq 1 12); do
        sleep 0.25
        if pgrep -x quickshell >/dev/null 2>&1; then
            return 0
        fi
    done

    echo "Quickshell exited unexpectedly; see $QS_LOG" >&2
    tail -n 20 "$QS_LOG" >&2 || true
    return 1
}

cmd="${1:-start}"

case "$cmd" in
    start|restart)
        start_quickshell
        ;;
    stop)
        stop_quickshell
        ;;
    backend)
        echo "quickshell"
        ;;
    status)
        echo "Configured shell: quickshell"
        if pgrep -x quickshell >/dev/null 2>&1; then
            echo "Running process: quickshell"
        else
            echo "Running process: none"
        fi
        ;;
    *)
        echo "Usage: $0 {start|restart|stop|backend|status}" >&2
        exit 1
        ;;
esac

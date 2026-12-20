#!/usr/bin/env bash
# Quickshell notification & Do Not Disturb controller.
set -euo pipefail

cmd="${1:-backend}"

case "$cmd" in
    start)
        exit 0
        ;;
    dnd-on)
        quickshell ipc call shell setDnd on >/dev/null 2>&1 || true
        ;;
    dnd-off)
        quickshell ipc call shell setDnd off >/dev/null 2>&1 || true
        ;;
    dnd-toggle)
        quickshell ipc call shell setDnd toggle >/dev/null 2>&1 || true
        ;;
    panel)
        quickshell ipc call shell toggleControlCentre >/dev/null 2>&1 || true
        ;;
    backend)
        echo "quickshell"
        ;;
    *)
        echo "Usage: $0 {start|dnd-on|dnd-off|dnd-toggle|panel|backend}" >&2
        exit 1
        ;;
esac

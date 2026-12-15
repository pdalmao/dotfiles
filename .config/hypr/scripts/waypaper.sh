#!/usr/bin/env bash
if [[ "$#" -eq 0 ]] && pgrep -x quickshell >/dev/null 2>&1; then
    quickshell ipc call shell toggleWallpapers >/dev/null 2>&1 && exit 0
fi
if command -v waypaper >/dev/null 2>&1; then
    echo ":: Launching waypaper"
    waypaper "$@" &
else
    echo ":: waypaper not found"
fi

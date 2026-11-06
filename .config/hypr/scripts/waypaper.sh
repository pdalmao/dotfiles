#!/usr/bin/env bash
if command -v waypaper >/dev/null 2>&1; then
    echo ":: Launching waypaper"
    waypaper "$@" &
else
    echo ":: waypaper not found"
fi

#!/usr/bin/env bash
if systemctl --user is-enabled hypridle >/dev/null 2>&1 || systemctl --user is-active hypridle >/dev/null 2>&1; then
    systemctl --user restart hypridle
else
    killall hypridle 2>/dev/null || true
    sleep 1
    nohup hypridle >/dev/null 2>&1 &
fi
notify-send "hypridle has been restarted."

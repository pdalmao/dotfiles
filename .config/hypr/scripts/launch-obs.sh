#!/usr/bin/env bash
# Wait for linuxmix virtual sinks (Game & Chat) before starting OBS so all audio tracks bind properly.

for _ in $(seq 1 15); do
    sinks=$(pactl list sinks short 2>/dev/null)
    if grep -qw "Game" <<< "$sinks" && grep -qw "Chat" <<< "$sinks"; then
        break
    fi
    /usr/bin/linuxmixctl -e >/dev/null 2>&1 || true
    sleep 1
done

rm -rf /home/pda/.config/obs-studio/.sentinel
exec obs --startreplaybuffer --minimize-to-tray

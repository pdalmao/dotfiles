#!/usr/bin/env bash
# Ensure linuxmix virtual sinks are nudged if the headset is already on;
# obs-pipewire-audio-capture handles hotplugging automatically when the headset wakes later.
/usr/bin/linuxmixctl -e >/dev/null 2>&1 || true

rm -rf /home/pda/.config/obs-studio/.sentinel
exec obs --startreplaybuffer --minimize-to-tray

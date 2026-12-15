#!/usr/bin/env bash
# Unified replay buffer controller (gpu-screen-recorder <-> OBS Studio based on features.lua).
set -euo pipefail

FEATURES_FILE="$HOME/.config/hypr/conf/features.lua"
DEFAULT_CLIP_DIR="/run/media/pda/HDD/videos/obs"
FALLBACK_CLIP_DIR="$HOME/Videos/Replays"
IDLE_FLAG="/tmp/gsr-idle-paused"

if [[ -d "$DEFAULT_CLIP_DIR" ]]; then
    CLIP_DIR="$DEFAULT_CLIP_DIR"
else
    CLIP_DIR="$FALLBACK_CLIP_DIR"
    mkdir -p "$CLIP_DIR"
fi

desired_backend="obs"
if [[ -f "$FEATURES_FILE" ]]; then
    parsed=$(sed -n 's/^[[:space:]]*recorder[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$FEATURES_FILE" | head -n1)
    [[ -n "$parsed" ]] && desired_backend="$parsed"
fi

active_backend() {
    if [[ "$desired_backend" == "gsr" ]] && command -v gpu-screen-recorder >/dev/null 2>&1; then
        echo "gsr"
    else
        echo "obs"
    fi
}

refresh_waybar() {
    pkill -USR2 -f '[o]bs-replay.py' >/dev/null 2>&1 || true
}

GSR_PATTERN='^(/usr/bin/)?gpu-screen-recorder([[:space:]]|$)'

gsr_running() {
    pgrep -f "$GSR_PATTERN" >/dev/null 2>&1
}

start_gsr() {
    if gsr_running; then
        refresh_waybar
        return 0
    fi

    /usr/bin/linuxmixctl -e >/dev/null 2>&1 || true

    local devs="" has_chatmix=0 audio_args=()
    for _ in $(seq 1 25); do
        devs="$(gpu-screen-recorder --list-audio-devices 2>/dev/null || true)"
        if grep -q "^Game\.monitor|" <<<"$devs" && grep -q "^Chat\.monitor|" <<<"$devs"; then
            has_chatmix=1
            break
        fi
        /usr/bin/linuxmixctl -e >/dev/null 2>&1 || true
        sleep 0.2
    done

    if [[ "$has_chatmix" -eq 1 ]]; then
        audio_args=(
            -a "Game.monitor|Chat.monitor|default_input"
            -a "Game.monitor"
            -a "Chat.monitor"
            -a "default_input"
        )
    else
        audio_args=(
            -a "default_output|default_input"
            -a "default_output"
            -a "default_input"
        )
    fi

    setsid -f gpu-screen-recorder \
        -w DP-1 \
        -f 60 \
        -r 120 \
        -c mp4 \
        -k hevc \
        -q very_high \
        -replay-storage ram \
        "${audio_args[@]}" \
        -o "$CLIP_DIR" \
        </dev/null >/tmp/gsr.log 2>&1

    sleep 0.3
    refresh_waybar
}

stop_gsr() {
    if gsr_running; then
        pkill -SIGINT -f "$GSR_PATTERN" >/dev/null 2>&1 || true
        for _ in $(seq 1 20); do
            gsr_running || break
            sleep 0.1
        done
    fi
    refresh_waybar
}

start_obs() {
    if ! pgrep -x obs >/dev/null 2>&1; then
        setsid -f "$HOME/.config/hypr/scripts/launch-obs.sh" --startreplaybuffer </dev/null >/dev/null 2>&1
    else
        obs-cmd replay start >/dev/null 2>&1 || true
    fi
    refresh_waybar
}

stop_obs_replay() {
    obs-cmd replay stop >/dev/null 2>&1 || true
    refresh_waybar
}

backend="$(active_backend)"
cmd="${1:-start}"

case "$cmd" in
    backend)
        echo "$backend"
        ;;
    start)
        if [[ "$backend" == "gsr" ]]; then
            start_gsr
        else
            start_obs
        fi
        ;;
    stop)
        if [[ "$backend" == "gsr" ]]; then
            stop_gsr
        else
            stop_obs_replay
        fi
        ;;
    toggle)
        if [[ "$backend" == "gsr" ]]; then
            if gsr_running; then
                stop_gsr
            else
                start_gsr
            fi
        else
            if ! pgrep -x obs >/dev/null 2>&1; then
                start_obs
            else
                obs-cmd replay toggle >/dev/null 2>&1 || true
                refresh_waybar
            fi
        fi
        ;;
    save)
        if [[ "$backend" == "gsr" ]]; then
            if gsr_running; then
                pkill -SIGUSR1 -f "$GSR_PATTERN"
                paplay /usr/share/sounds/freedesktop/stereo/message.oga >/dev/null 2>&1 &
                pkill -USR1 -f '[o]bs-replay.py' >/dev/null 2>&1 || true
                notify-send -t 1500 -h string:x-canonical-private-synchronous:replay "Clip saved!" "Saved last 2m via GPU Screen Recorder"
            else
                notify-send -t 2000 -h string:x-canonical-private-synchronous:replay "Replay paused" "GPU Screen Recorder is not running"
            fi
        else
            if obs-cmd replay save >/dev/null 2>&1; then
                paplay /usr/share/sounds/freedesktop/stereo/message.oga >/dev/null 2>&1 &
                pkill -USR1 -f '[o]bs-replay.py' >/dev/null 2>&1 || true
                notify-send -t 1500 -h string:x-canonical-private-synchronous:replay "Clip saved!" "Saved last 2m via OBS Replay Buffer"
            else
                notify-send -t 2000 -h string:x-canonical-private-synchronous:replay "Replay paused" "OBS Replay Buffer is not running"
            fi
        fi
        ;;
    switch)
        if [[ "$backend" == "gsr" ]]; then
            if pgrep -x obs >/dev/null 2>&1; then
                obs-cmd replay stop >/dev/null 2>&1 || true
                pkill -TERM -x obs >/dev/null 2>&1 || true
                for _ in $(seq 1 25); do
                    pgrep -x obs >/dev/null 2>&1 || break
                    sleep 0.1
                done
            fi
            start_gsr
        else
            stop_gsr
            start_obs
        fi
        ;;
    idle-pause)
        if [[ "$backend" == "gsr" ]] && gsr_running; then
            touch "$IDLE_FLAG"
            stop_gsr
        fi
        ;;
    idle-resume)
        if [[ "$backend" == "gsr" ]] && [[ -f "$IDLE_FLAG" ]]; then
            rm -f "$IDLE_FLAG"
            sleep 2
            start_gsr
        fi
        ;;
    restart)
        if [[ "$backend" == "gsr" ]]; then
            stop_gsr
            start_gsr
        else
            stop_obs_replay
            start_obs
        fi
        ;;
    *)
        echo "Usage: $0 {start|stop|restart|toggle|save|switch|backend|idle-pause|idle-resume}" >&2
        exit 1
        ;;
esac

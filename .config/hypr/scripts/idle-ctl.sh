#!/usr/bin/env bash
# Idle action controller for hypridle.
# Prevents screens off, locking, and suspending when a video or game is active
# (fullscreen or windowed), while still allowing idle during music-only playback.
set -euo pipefail

STATE_FLAG="${XDG_RUNTIME_DIR:-/tmp}/hypridle-screen-off"
LOCK_FLAG="${XDG_RUNTIME_DIR:-/tmp}/hyprlock-active"

inhibit_reason() {
    # 1. Any fullscreen window (game, video, presentation, etc.)
    local fs_count
    fs_count=$(hyprctl clients -j 2>/dev/null | jq '[.[] | select(.fullscreen != 0)] | length' 2>/dev/null || echo 0)
    if [[ "$fs_count" -gt 0 ]]; then
        echo "fullscreen"
        return 0
    fi

    # 2. Any running game window (even windowed)
    local game_count
    game_count=$(hyprctl clients -j 2>/dev/null | jq '[.[] | select(
        ((.tags // []) | index("steam_game") != null) or
        (.class | test("^(steam_app_.*|gamescope|cs2|dota2|Minecraft.*|PrismLauncher|dolphin-emu|wine|.*\\.exe)$"; "i")) or
        (.initialClass | test("^(steam_app_.*|gamescope|cs2|dota2|Minecraft.*|PrismLauncher|dolphin-emu|wine|.*\\.exe)$"; "i"))
    )] | length' 2>/dev/null || echo 0)
    if [[ "$game_count" -gt 0 ]]; then
        echo "game"
        return 0
    fi

    # 3. Any active browser or video player playback (even windowed)
    # Music-only players (e.g. Spotifast / Spotify) are intentionally excluded.
    local players player status
    players=$(playerctl -l 2>/dev/null || true)
    if [[ -n "$players" ]]; then
        while IFS= read -r player; do
            [[ -z "$player" ]] && continue
            status=$(playerctl -p "$player" status 2>/dev/null || true)
            if [[ "$status" == "Playing" ]]; then
                if [[ "$player" =~ (firefox|zen|chromium|brave|edge|vlc|mpv|celluloid|freetube|plex|jellyfin) ]]; then
                    echo "video:$player"
                    return 0
                fi
            fi
        done <<< "$players"
    fi

    return 1
}

should_inhibit() {
    inhibit_reason >/dev/null 2>&1
}

cmd="${1:-status}"

case "$cmd" in
    screen-off)
        if should_inhibit; then
            exit 0
        fi
        touch "$STATE_FLAG"
        "$HOME/.config/hypr/scripts/replay-ctl.sh" idle-pause >/dev/null 2>&1 || true
        hyprctl eval 'hl.dispatch(hl.dsp.dpms({ action = "off" }))' >/dev/null 2>&1 || true
        quickshell ipc call shell pauseStandup >/dev/null 2>&1 || true
        ;;
    screen-on)
        if [[ -f "$LOCK_FLAG" ]] || pidof hyprlock >/dev/null 2>&1; then
            hyprctl eval 'hl.dispatch(hl.dsp.dpms({ action = "on", monitor = "DP-1" })); hl.dispatch(hl.dsp.dpms({ action = "off", monitor = "DP-2" }))' >/dev/null 2>&1 || true
        else
            hyprctl eval 'hl.dispatch(hl.dsp.dpms({ action = "on" }))' >/dev/null 2>&1 || true
        fi
        if [[ -f "$STATE_FLAG" ]]; then
            rm -f "$STATE_FLAG" 2>/dev/null || true
            "$HOME/.config/hypr/scripts/replay-ctl.sh" idle-resume >/dev/null 2>&1 || true
            quickshell ipc call shell resetStandup >/dev/null 2>&1 || true
        fi
        ;;
    wake-from-sleep)
        rm -f "$STATE_FLAG" 2>/dev/null || true
        if [[ -f "$LOCK_FLAG" ]] || pidof hyprlock >/dev/null 2>&1; then
            hyprctl eval 'hl.config({ misc = { mouse_move_enables_dpms = false, key_press_enables_dpms = false } }); hl.dispatch(hl.dsp.dpms({ action = "on", monitor = "DP-1" })); hl.dispatch(hl.dsp.dpms({ action = "off", monitor = "DP-2" }))' >/dev/null 2>&1 || true
            setsid -f bash -c 'for d in 0.8 1.5; do sleep "$d"; [[ -f "'"$LOCK_FLAG"'" ]] && hyprctl eval '\''hl.dispatch(hl.dsp.dpms({ action = "off", monitor = "DP-2" }))'\'' >/dev/null 2>&1 || exit 0; done' </dev/null >/dev/null 2>&1
        else
            hyprctl eval 'hl.dispatch(hl.dsp.dpms({ action = "on" }))' >/dev/null 2>&1 || true
        fi
        "$HOME/.config/hypr/scripts/replay-ctl.sh" idle-resume >/dev/null 2>&1 || true
        setsid -f "$HOME/.config/hypr/scripts/hyprshade.sh" wake </dev/null >/dev/null 2>&1
        quickshell ipc call shell resetStandup >/dev/null 2>&1 || true
        ;;
    lock)
        if should_inhibit || pidof hyprlock >/dev/null 2>&1; then
            exit 0
        fi
        loginctl lock-session
        ;;
    suspend)
        if should_inhibit; then
            exit 0
        fi
        systemctl suspend
        ;;
    status)
        if reason=$(inhibit_reason); then
            echo "inhibited ($reason)"
        else
            echo "idle-ready"
        fi
        ;;
    *)
        echo "Usage: $0 {screen-off|screen-on|wake-from-sleep|lock|suspend|status}" >&2
        exit 1
        ;;
esac

#!/usr/bin/env bash
# =============================================================================
# Drift Screensaver Manager for Dual Monitors
# - Spawns a dedicated fullscreen Alacritty instance running Drift on each monitor
# - Randomly selects a scene for each monitor independently
# - Inhibits activation when gaming, watching video, or already locked
# - Tracks idle phase so dismissing returns to desktop (<10m) or lockscreen (>=10m)
# =============================================================================

export PATH="$HOME/.local/bin:$PATH"

STATE_DIR="/tmp/drift-screensaver"
PID_FILE="${STATE_DIR}/pids"
LOCK_MARK="${STATE_DIR}/locked"

mkdir -p "$STATE_DIR"

# -----------------------------------------------------------------------------
# Inhibition Checks
# -----------------------------------------------------------------------------
should_inhibit() {
    # 1. Do not start if session is already locked
    if pidof hyprlock >/dev/null 2>&1; then
        return 0
    fi

    # 2. Inhibit if any window is fullscreen
    local fullscreen_count
    fullscreen_count=$(hyprctl clients -j 2>/dev/null | jq '[.[] | select(.fullscreen != 0 and (.class | startswith("drift-screensaver") | not))] | length' 2>/dev/null || echo 0)
    if [[ "$fullscreen_count" -gt 0 ]]; then
        return 0
    fi

    # 3. Inhibit if any game is actively running (steam games, wine, lutris, etc.)
    local game_count
    game_count=$(hyprctl clients -j 2>/dev/null | jq '[.[] | select(
        (.class | test("^(steam_app_.*|gamescope|cs2|dota2|lutris|heroic|Minecraft.*|PrismLauncher|wine|.*\\.exe)$"; "i")) or
        (.initialClass | test("^(steam_app_.*|gamescope|cs2|dota2|lutris|heroic|Minecraft.*|PrismLauncher|wine|.*\\.exe)$"; "i"))
    )] | length' 2>/dev/null || echo 0)
    if [[ "$game_count" -gt 0 ]]; then
        return 0
    fi

    # 4. Inhibit if media is actively playing in browsers or media players (ignoring background music players)
    local players
    players=$(playerctl -l 2>/dev/null || true)
    if [[ -n "$players" ]]; then
        while IFS= read -r player; do
            [[ -z "$player" ]] && continue
            local status
            status=$(playerctl -p "$player" status 2>/dev/null || true)
            if [[ "$status" == "Playing" ]]; then
                # If player is a browser or video player (Firefox, Zen, Chromium, mpv, vlc), inhibit
                if [[ "$player" =~ (firefox|zen|chromium|brave|edge|vlc|mpv|celluloid) ]]; then
                    return 0
                fi
            fi
        done <<< "$players"
    fi

    # 5. Inhibit if uncorked/active audio is playing from video or games (PipeWire / PulseAudio)
    local uncorked_streams
    uncorked_streams=$(pactl list sink-inputs 2>/dev/null | awk '
        /Sink Input/ { corked=0; app="" }
        /Corked: no/ { corked=1 }
        /application.name =/ { gsub(/.*= "|"$/, "", $0); app=$0 }
        /^$/ {
            if (corked && app != "" && app !~ /^(spotifast|Spotify)$/) {
                print app
            }
        }' || true)
    if [[ -n "$uncorked_streams" ]]; then
        return 0
    fi

    return 1
}

# -----------------------------------------------------------------------------
# Start Screensaver
# -----------------------------------------------------------------------------
start_screensaver() {
    # If already running, do nothing
    if [[ -s "$PID_FILE" ]]; then
        if kill -0 $(head -n 1 "$PID_FILE") 2>/dev/null; then
            return 0
        fi
        rm -f "$PID_FILE"
    fi

    if should_inhibit; then
        return 0
    fi

    # Clear previous lock marker
    rm -f "$LOCK_MARK"

    # Save active window address so focus can be restored later
    hyprctl activewindow -j 2>/dev/null | jq -r '.address // empty' > "${STATE_DIR}/prev_window" 2>/dev/null || true

    # Query available scenes
    local scenes
    mapfile -t scenes < <(drift list scenes 2>/dev/null | grep -E '^[a-z]+$' || true)
    if [[ ${#scenes[@]} -eq 0 ]]; then
        scenes=("constellation" "particles" "waveform" "starfield" "rain" "orrery" "boids" "plasma")
    fi

    # Random scene selection
    local scene1="${scenes[RANDOM % ${#scenes[@]}]}"
    local scene2="${scenes[RANDOM % ${#scenes[@]}]}"

    # Launch fullscreen Alacritty running drift for each monitor
    # font.size is scaled up so scenes richly fill both monitors (3440x1440 ultrawide and 1440x2560 vertical)
    alacritty --class drift-screensaver-dp1,drift-screensaver-dp1 \
        -o 'window.startup_mode="Fullscreen"' \
        -o 'window.padding.x=0' \
        -o 'window.padding.y=0' \
        -o 'font.size=15.0' \
        -o 'cursor.style.shape="Block"' \
        -o 'cursor.style.blinking="Never"' \
        -e drift -s "$scene1" --duration 0 --exit-on-mouse &
    local pid1=$!

    alacritty --class drift-screensaver-dp2,drift-screensaver-dp2 \
        -o 'window.startup_mode="Fullscreen"' \
        -o 'window.padding.x=0' \
        -o 'window.padding.y=0' \
        -o 'font.size=24.0' \
        -o 'cursor.style.shape="Block"' \
        -o 'cursor.style.blinking="Never"' \
        -e drift -s "$scene2" --duration 0 --exit-on-mouse &
    local pid2=$!

    echo "$pid1" > "$PID_FILE"
    echo "$pid2" >> "$PID_FILE"

    # Background supervisor:
    # 1. Settle delay to let windows map without false cursor triggers
    # 2. Monitors for keyboard activity (drift exit) or deliberate mouse movement (>15px)
    # 3. Manages 10m lock mark and 11m screen power-off
    (
        local start_time=$(date +%s)
        sleep 1.5

        local start_pos
        start_pos=$(hyprctl cursorpos 2>/dev/null || echo "0, 0")
        local start_x=$(echo "$start_pos" | cut -d',' -f1 | tr -d ' ')
        local start_y=$(echo "$start_pos" | cut -d',' -f2 | tr -d ' ')

        while [[ -s "$PID_FILE" ]]; do
            # Detect keypress or click exit from either terminal
            if ! kill -0 "$pid1" 2>/dev/null || ! kill -0 "$pid2" 2>/dev/null; then
                "$0" on-activity
                break
            fi

            # Detect mouse movement beyond optical jitter threshold (15 pixels)
            local cur_pos
            cur_pos=$(hyprctl cursorpos 2>/dev/null || echo "0, 0")
            local cur_x=$(echo "$cur_pos" | cut -d',' -f1 | tr -d ' ')
            local cur_y=$(echo "$cur_pos" | cut -d',' -f2 | tr -d ' ')

            if [[ -n "$cur_x" && -n "$cur_y" && -n "$start_x" && -n "$start_y" ]]; then
                local dx=$(( cur_x - start_x ))
                local dy=$(( cur_y - start_y ))
                if (( dx*dx + dy*dy > 225 )); then
                    "$0" on-activity
                    break
                fi
            fi

            # Elapsed time phases:
            local now=$(date +%s)
            local elapsed=$(( now - start_time ))

            # 300s (5m of screensaver = 10m total idle) -> enter locked state
            if (( elapsed >= 300 )) && [[ ! -f "$LOCK_MARK" ]]; then
                touch "$LOCK_MARK"
            fi

            # 360s (6m of screensaver = 11m total idle) -> power down displays and lock
            if (( elapsed >= 360 )); then
                "$0" stop
                loginctl lock-session
                hyprctl dispatch 'hl.dsp.dpms("off")'
                break
            fi

            sleep 0.25
        done
    ) &
}

# -----------------------------------------------------------------------------
# Stop Screensaver
# -----------------------------------------------------------------------------
stop_screensaver() {
    if [[ -f "$PID_FILE" ]]; then
        while IFS= read -r pid; do
            [[ -n "$pid" ]] && kill -TERM "$pid" 2>/dev/null || true
        done < "$PID_FILE"
        rm -f "$PID_FILE"
    fi

    # Ensure any remaining drift instances are cleanly killed
    pkill -f "drift -s" 2>/dev/null || true

    # Restore previous window focus
    if [[ -f "${STATE_DIR}/prev_window" ]]; then
        local prev_win
        prev_win=$(cat "${STATE_DIR}/prev_window" 2>/dev/null || true)
        if [[ -n "$prev_win" ]]; then
            hyprctl dispatch focuswindow "address:${prev_win}" >/dev/null 2>&1 || true
        fi
        rm -f "${STATE_DIR}/prev_window"
    fi
}

# -----------------------------------------------------------------------------
# Mark Lock Phase (reached 10min timeout)
# -----------------------------------------------------------------------------
mark_lock() {
    touch "$LOCK_MARK"
}

# -----------------------------------------------------------------------------
# Activity Detected (Resume)
# -----------------------------------------------------------------------------
on_activity() {
    if [[ -f "$LOCK_MARK" ]]; then
        # 10m threshold reached: dismiss screensaver and lock session immediately
        stop_screensaver
        rm -f "$LOCK_MARK"
        loginctl lock-session
    else
        # Under 10m: dismiss screensaver and return straight to desktop
        stop_screensaver
    fi
}

# -----------------------------------------------------------------------------
# Dispatch Actions
# -----------------------------------------------------------------------------
case "$1" in
    start)
        start_screensaver
        ;;
    stop)
        stop_screensaver
        rm -f "$LOCK_MARK"
        ;;
    mark-lock)
        mark_lock
        ;;
    on-activity)
        on_activity
        ;;
    status)
        if [[ -s "$PID_FILE" ]]; then
            echo "running"
        else
            echo "stopped"
        fi
        ;;
    *)
        echo "Usage: $0 {start|stop|mark-lock|on-activity|status}"
        exit 1
        ;;
esac

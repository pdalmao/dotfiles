#!/usr/bin/env bash
#                                 __        __
#   ___ ___________ ___ ___  ___ / /  ___  / /_
#  (_-</ __/ __/ -_) -_) _ \(_-</ _ \/ _ \/ __/
# /___/\__/_/  \__/\__/_//_/___/_//_/\___/\__/
#
# Based on https://github.com/hyprwm/contrib/blob/main/grimblast/screenshot.sh

# API settings (token loaded from private ~/.config/secrets/screenshot.env)
API_UPLOAD_URL="https://images.nointe.rest/api/upload"
API_FILE_FIELD_NAME="sharex"
API_AUTH_TOKEN=""
if [[ -f "$HOME/.config/secrets/screenshot.env" ]]; then
    # shellcheck source=/dev/null
    source "$HOME/.config/secrets/screenshot.env"
elif [[ -f "$HOME/.config/hypr/scripts/.env" ]]; then
    # shellcheck source=/dev/null
    source "$HOME/.config/hypr/scripts/.env"
fi

NAME="screenshot_$(date +%d%m%Y_%H%M%S).jpg"
screenshot_folder="$HOME/Pictures/screenshots"
mkdir -p "$screenshot_folder"
target_file="$screenshot_folder/$NAME"

GIF_STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/screenshot_gif_state"
GIF_LOG_FILE="/tmp/wf-recorder-gif.log"

export GRIMBLAST_EDITOR="pinta"

# Quick instant mode: full screen
take_instant_full() {
    local quiet=0
    [[ "${1:-}" == "--quiet" ]] && quiet=1
    if grim "$target_file"; then
        if (( ! quiet )); then
            notify-send -t 2000 -i "$target_file" -h string:x-canonical-private-synchronous:screenshot \
                "Screenshot Saved" "$target_file"
        fi
        paplay /usr/share/sounds/freedesktop/stereo/screen-capture.oga &
    fi
}

# Quick instant mode: area selection
take_instant_area() {
    local quiet=0
    [[ "${1:-}" == "--quiet" ]] && quiet=1
    local pid_picker region

    # Freeze screen for region selection
    LD_PRELOAD="$HOME/.local/lib/libhyprpicker_notransform.so" hyprpicker -r -z &
    pid_picker=$!
    trap 'kill "$pid_picker" 2>/dev/null' EXIT
    sleep 0.1

    # User selects region; kill picker on cancel
    region=$(slurp -b "#00000080" -c "#888888ff" -w 1) || exit 0
    [[ -z "$region" ]] && exit 0

    # Capture frozen screen, then unfreeze and notify
    if grim -g "$region" "$target_file"; then
        kill "$pid_picker" 2>/dev/null
        trap - EXIT
        if (( ! quiet )); then
            notify-send -t 2000 -i "$target_file" -h string:x-canonical-private-synchronous:screenshot \
                "Screenshot Saved" "$target_file"
        fi
        paplay /usr/share/sounds/freedesktop/stereo/screen-capture.oga &
    else
        kill "$pid_picker" 2>/dev/null
        trap - EXIT
        return 1
    fi
}

take_instant_output() {
    local quiet=0
    [[ "${1:-}" == "--quiet" ]] && quiet=1
    if grimblast save output "$target_file"; then
        if (( ! quiet )); then
            notify-send -t 2000 -i "$target_file" -h string:x-canonical-private-synchronous:screenshot \
                "Screenshot Saved" "$target_file"
        fi
        paplay /usr/share/sounds/freedesktop/stereo/screen-capture.oga &
    fi
}

# Upload saved screenshot to custom API
upload_screenshot() {
    local uploaded_file="$target_file"
    local SHAREABLE_URL mime_type

    if [[ ! -f "$uploaded_file" ]]; then
        notify-send -t 3000 -h string:x-canonical-private-synchronous:screenshot \
            "Upload Failed 🛑" "Screenshot file not found: $uploaded_file"
        return 1
    fi

    # Copy raw image to clipboard first so both image and URL remain in Vicinae clipboard history
    mime_type=$(file --brief --mime-type "$uploaded_file" 2>/dev/null)
    [[ "$mime_type" == image/* ]] || mime_type="image/png"
    wl-copy --type "$mime_type" < "$uploaded_file"

    local label="Screenshot"
    [[ "$mime_type" == "image/gif" ]] && label="GIF"

    SHAREABLE_URL=$(curl -s -X POST "$API_UPLOAD_URL" \
        -H "x-api-key: $API_AUTH_TOKEN" \
        -F "$API_FILE_FIELD_NAME=@$uploaded_file"
    )

    if [[ "$SHAREABLE_URL" == http* ]]; then
        printf '%s' "$SHAREABLE_URL" | wl-copy
        notify-send -t 4000 -i "$uploaded_file" -h string:x-canonical-private-synchronous:screenshot \
            "$label Uploaded" "URL & $label copied to clipboard:
$SHAREABLE_URL"
    else
        notify-send -t 5000 -i "$uploaded_file" -h string:x-canonical-private-synchronous:screenshot \
            "Upload Error ⚠️" "$label is still in clipboard. Server Response: $SHAREABLE_URL"
        return 1
    fi
}

upload_screenshot_timer() {
    timer
    grimblast save "$option_type_screenshot" "$target_file"
    upload_screenshot
}

notify_quickshell_gif() {
    local payload="$1"
    pgrep -x quickshell >/dev/null 2>&1 || return 0
    quickshell ipc call shell updateGifRecorder "$payload" >/dev/null 2>&1 || true
}

resolve_region_monitor() {
    local region="$1"
    python3 - "$region" <<'PY'
import json, re, subprocess, sys

m = re.match(r"^\s*(-?\d+),(-?\d+)\s+(\d+)x(\d+)\s*$", sys.argv[1])
if not m:
    print("DP-1|0|0|300|200")
    sys.exit(0)
gx, gy, rw, rh = map(int, m.groups())
cx, cy = gx + rw / 2.0, gy + rh / 2.0

try:
    mons = json.loads(subprocess.check_output(["hyprctl", "monitors", "-j"], text=True, timeout=1.5))
except Exception:
    mons = []

chosen = None
for mon in mons:
    mx, my = mon.get("x", 0), mon.get("y", 0)
    scale = mon.get("scale", 1) or 1
    w, h = mon.get("width", 1920) / scale, mon.get("height", 1080) / scale
    if (mon.get("transform", 0) % 2) == 1:
        w, h = h, w
    if mx <= cx < mx + w and my <= cy < my + h:
        chosen = (mon["name"], int(round(gx - mx)), int(round(gy - my)), rw, rh)
        break

if chosen is None and mons:
    mon = mons[0]
    chosen = (mon["name"], max(0, int(round(gx - mon.get("x", 0)))), max(0, int(round(gy - mon.get("y", 0)))), rw, rh)
elif chosen is None:
    chosen = ("DP-1", max(0, gx), max(0, gy), rw, rh)

print(f"{chosen[0]}|{chosen[1]}|{chosen[2]}|{chosen[3]}|{chosen[4]}")
PY
}

emit_gif_state() {
    local active="$1"
    if [[ "$active" != "true" ]]; then
        notify_quickshell_gif '{"active":false}'
        return 0
    fi
    local mon lx ly rw rh status elapsed_ms
    IFS= read -r mon < "$GIF_STATE_DIR/monitor" || mon="DP-1"
    IFS= read -r lx < "$GIF_STATE_DIR/local_x" || lx="0"
    IFS= read -r ly < "$GIF_STATE_DIR/local_y" || ly="0"
    IFS= read -r rw < "$GIF_STATE_DIR/width" || rw="300"
    IFS= read -r rh < "$GIF_STATE_DIR/height" || rh="200"
    IFS= read -r status < "$GIF_STATE_DIR/status" || status="recording"
    IFS= read -r elapsed_ms < "$GIF_STATE_DIR/elapsed_ms" || elapsed_ms="0"

    local payload
    payload=$(printf '{"active":true,"monitor":"%s","x":%d,"y":%d,"w":%d,"h":%d,"status":"%s","elapsedMs":%s}' \
        "$mon" "$lx" "$ly" "$rw" "$rh" "$status" "$elapsed_ms")
    notify_quickshell_gif "$payload"
}

stop_current_segment() {
    local rec_pid="" started_ms=0 elapsed_ms=0 now_ms=0
    [[ -f "$GIF_STATE_DIR/pid" ]] && IFS= read -r rec_pid < "$GIF_STATE_DIR/pid" || true
    rm -f "$GIF_STATE_DIR/pid"
    if [[ -n "$rec_pid" ]] && kill -0 "$rec_pid" 2>/dev/null; then
        kill -SIGINT "$rec_pid" 2>/dev/null || true
        for _ in $(seq 1 50); do
            kill -0 "$rec_pid" 2>/dev/null || break
            sleep 0.1
        done
    fi
    [[ -f "$GIF_STATE_DIR/started_ms" ]] && IFS= read -r started_ms < "$GIF_STATE_DIR/started_ms" || true
    [[ -f "$GIF_STATE_DIR/elapsed_ms" ]] && IFS= read -r elapsed_ms < "$GIF_STATE_DIR/elapsed_ms" || true
    now_ms=$(date +%s%3N)
    if (( started_ms > 0 && now_ms > started_ms )); then
        elapsed_ms=$(( elapsed_ms + now_ms - started_ms ))
        printf '%s\n' "$elapsed_ms" > "$GIF_STATE_DIR/elapsed_ms"
    fi
    rm -f "$GIF_STATE_DIR/started_ms"
}

start_gif_segment() {
    local region="" seg_idx=0 seg_file="" rec_pid=""
    IFS= read -r region < "$GIF_STATE_DIR/region"
    [[ -f "$GIF_STATE_DIR/seg_index" ]] && IFS= read -r seg_idx < "$GIF_STATE_DIR/seg_index" || true
    seg_idx=$(( seg_idx + 1 ))
    printf '%s\n' "$seg_idx" > "$GIF_STATE_DIR/seg_index"

    seg_file="$GIF_STATE_DIR/seg_$(printf '%03d' "$seg_idx").mkv"
    wf-recorder -D -g "$region" -r 15 -x yuv420p -f "$seg_file" </dev/null >"$GIF_LOG_FILE" 2>&1 &
    rec_pid=$!
    printf '%s\n' "$rec_pid" > "$GIF_STATE_DIR/pid"
    date +%s%3N > "$GIF_STATE_DIR/started_ms"
    printf 'recording\n' > "$GIF_STATE_DIR/status"
    disown "$rec_pid" 2>/dev/null || true

    sleep 0.25
    if ! kill -0 "$rec_pid" 2>/dev/null; then
        rm -rf "$GIF_STATE_DIR"
        emit_gif_state false
        local err_tail
        err_tail=$(tail -n 3 "$GIF_LOG_FILE" 2>/dev/null || true)
        notify-send -t 4000 -h string:x-canonical-private-synchronous:screenshot \
            "GIF Recording Failed" "${err_tail:-wf-recorder exited immediately}"
        return 1
    fi

    emit_gif_state true
}

pause_gif_recording() {
    [[ -f "$GIF_STATE_DIR/status" ]] || return 0
    local status=""
    IFS= read -r status < "$GIF_STATE_DIR/status" || true
    [[ "$status" == "recording" ]] || return 0
    stop_current_segment
    printf 'paused\n' > "$GIF_STATE_DIR/status"
    emit_gif_state true
}

resume_gif_recording() {
    [[ -f "$GIF_STATE_DIR/status" ]] || return 0
    local status=""
    IFS= read -r status < "$GIF_STATE_DIR/status" || true
    [[ "$status" == "paused" ]] || return 0
    start_gif_segment
}

toggle_pause_gif_recording() {
    [[ -f "$GIF_STATE_DIR/status" ]] || return 0
    local status=""
    IFS= read -r status < "$GIF_STATE_DIR/status" || true
    if [[ "$status" == "recording" ]]; then
        pause_gif_recording
    elif [[ "$status" == "paused" ]]; then
        resume_gif_recording
    fi
}

finish_gif_recording() {
    [[ -d "$GIF_STATE_DIR" ]] || return 0
    local status="" mode="--upload"
    [[ -f "$GIF_STATE_DIR/status" ]] && IFS= read -r status < "$GIF_STATE_DIR/status" || true
    [[ -f "$GIF_STATE_DIR/mode" ]] && IFS= read -r mode < "$GIF_STATE_DIR/mode" || true

    if [[ "$status" == "recording" ]]; then
        stop_current_segment
    fi
    emit_gif_state false

    local segs=() f
    for f in "$GIF_STATE_DIR"/seg_*.mkv; do
        [[ -s "$f" ]] && segs+=("$f")
    done

    if [[ "${#segs[@]}" -eq 0 ]]; then
        rm -rf "$GIF_STATE_DIR"
        notify-send -t 3000 -h string:x-canonical-private-synchronous:screenshot \
            "GIF Failed" "No video data captured."
        return 1
    fi

    local gif_file="$screenshot_folder/gif_$(date +%d%m%Y_%H%M%S).gif"
    notify-send -t 4000 -h string:x-canonical-private-synchronous:screenshot \
        "Encoding GIF…" "Optimising palette & uploading"

    local ffmpeg_ok=0
    local vf_chain="fps=15,scale='min(1280,iw)':-2:flags=lanczos,split[s0][s1];[s0]palettegen=stats_mode=diff[p];[s1][p]paletteuse=dither=bayer:bayer_scale=3"
    if [[ "${#segs[@]}" -eq 1 ]]; then
        ffmpeg -y -v error -i "${segs[0]}" -vf "$vf_chain" -loop 0 "$gif_file" && ffmpeg_ok=1 || ffmpeg_ok=0
    else
        local concat_list="$GIF_STATE_DIR/concat.txt"
        : > "$concat_list"
        for f in "${segs[@]}"; do
            printf "file '%s'\n" "$f" >> "$concat_list"
        done
        ffmpeg -y -v error -f concat -safe 0 -i "$concat_list" -vf "$vf_chain" -loop 0 "$gif_file" && ffmpeg_ok=1 || ffmpeg_ok=0
    fi

    rm -rf "$GIF_STATE_DIR"
    if [[ "$ffmpeg_ok" -ne 1 ]]; then
        rm -f "$gif_file"
        notify-send -t 3000 -h string:x-canonical-private-synchronous:screenshot \
            "GIF Encode Failed" "Check ffmpeg conversion."
        return 1
    fi

    paplay /usr/share/sounds/freedesktop/stereo/screen-capture.oga &

    if [[ "$mode" == "--upload" ]]; then
        target_file="$gif_file"
        upload_screenshot
    else
        wl-copy --type "image/gif" < "$gif_file"
        notify-send -t 3000 -i "$gif_file" -h string:x-canonical-private-synchronous:screenshot \
            "GIF Saved" "$gif_file"
    fi
}

abort_gif_recording() {
    [[ -d "$GIF_STATE_DIR" ]] || { emit_gif_state false; return 0; }
    local status=""
    [[ -f "$GIF_STATE_DIR/status" ]] && IFS= read -r status < "$GIF_STATE_DIR/status" || true
    [[ "$status" == "recording" ]] && stop_current_segment
    rm -rf "$GIF_STATE_DIR"
    emit_gif_state false
    notify-send -t 2000 -h string:x-canonical-private-synchronous:screenshot \
        "GIF Cancelled" "Recording discarded"
}

toggle_gif_recording() {
    local mode="${1:---upload}"

    if [[ -f "$GIF_STATE_DIR/status" ]]; then
        finish_gif_recording
        return $?
    fi

    rm -rf "$GIF_STATE_DIR"
    local region
    region=$(slurp -b "#00000080" -c "#e06c75ff" -w 2) || return 0
    [[ -z "$region" ]] && return 0

    mkdir -p "$GIF_STATE_DIR"
    local geom mon lx ly rw rh
    geom=$(resolve_region_monitor "$region")
    IFS='|' read -r mon lx ly rw rh <<<"$geom"

    printf '%s\n' "$region" > "$GIF_STATE_DIR/region"
    printf '%s\n' "$mode" > "$GIF_STATE_DIR/mode"
    printf '%s\n' "$mon" > "$GIF_STATE_DIR/monitor"
    printf '%s\n' "$lx" > "$GIF_STATE_DIR/local_x"
    printf '%s\n' "$ly" > "$GIF_STATE_DIR/local_y"
    printf '%s\n' "$rw" > "$GIF_STATE_DIR/width"
    printf '%s\n' "$rh" > "$GIF_STATE_DIR/height"
    printf '0\n' > "$GIF_STATE_DIR/seg_index"
    printf '0\n' > "$GIF_STATE_DIR/elapsed_ms"

    if start_gif_segment && ! pgrep -x quickshell >/dev/null 2>&1; then
        notify-send -t 3000 -h string:x-canonical-private-synchronous:screenshot \
            "Recording GIF ●" "Press Ctrl+Shift+Print again to stop & upload"
    fi
}

# Handle instant flags
case "${1:-}" in
    --instant)
        take_instant_full
        exit 0
        ;;
    --instant-area)
        take_instant_area
        exit 0
        ;;
    --upload-full)
        take_instant_output --quiet && upload_screenshot
        exit 0
        ;;
    --upload-area)
        take_instant_area --quiet && upload_screenshot
        exit 0
        ;;
    --upload-gif)
        toggle_gif_recording --upload
        exit 0
        ;;
    --instant-gif)
        toggle_gif_recording --local
        exit 0
        ;;
    --gif-toggle-pause)
        toggle_pause_gif_recording
        exit 0
        ;;
    --gif-stop)
        finish_gif_recording
        exit 0
        ;;
    --gif-abort)
        abort_gif_recording
        exit 0
        ;;
    --upload-file)
        if [[ -n "${2:-}" && -f "${2:-}" ]]; then
            target_file="$2"
            upload_screenshot
        fi
        exit 0
        ;;
esac

# Options
option_1="Immediate"
option_2="Delayed"

option_capture_1="Capture Everything"
option_capture_2="Capture Active Display"
option_capture_3="Capture Selection"

option_time_1="5s"
option_time_2="10s"
option_time_3="20s"
option_time_4="30s"
option_time_5="60s"

upload='Upload'
copy='Copy'
save='Save'
copy_save='Copy & Save'
edit='Edit'

rofi_cmd() {
    rofi -dmenu -replace -config "$HOME/.config/rofi/config-screenshot.rasi" -i -no-show-icons -l 2 -width 30 -p "Take screenshot"
}

run_rofi() {
    printf '%s\n%s\n' "$option_1" "$option_2" | rofi_cmd
}

timer_cmd() {
    rofi -dmenu -replace -config "$HOME/.config/rofi/config-screenshot.rasi" -i -no-show-icons -l 5 -width 30 -p "Choose timer"
}

timer_exit() {
    printf '%s\n' "$option_time_1" "$option_time_2" "$option_time_3" "$option_time_4" "$option_time_5" | timer_cmd
}

timer_run() {
    selected_timer="$(timer_exit)"
    case "$selected_timer" in
        "$option_time_1") countdown=5 ;;
        "$option_time_2") countdown=10 ;;
        "$option_time_3") countdown=20 ;;
        "$option_time_4") countdown=30 ;;
        "$option_time_5") countdown=60 ;;
        *) exit 0 ;;
    esac
}

type_screenshot_cmd() {
    rofi -dmenu -replace -config "$HOME/.config/rofi/config-screenshot.rasi" -i -no-show-icons -l 3 -width 30 -p "Type of screenshot"
}

type_screenshot_exit() {
    printf '%s\n' "$option_capture_1" "$option_capture_2" "$option_capture_3" | type_screenshot_cmd
}

type_screenshot_run() {
    selected_type_screenshot="$(type_screenshot_exit)"
    case "$selected_type_screenshot" in
        "$option_capture_1") option_type_screenshot=screen ;;
        "$option_capture_2") option_type_screenshot=output ;;
        "$option_capture_3") option_type_screenshot=area ;;
        *) exit 0 ;;
    esac
}

copy_save_editor_cmd() {
    rofi -dmenu -replace -config "$HOME/.config/rofi/config-screenshot.rasi" -i -no-show-icons -l 5 -width 30 -p "How to save"
}

copy_save_editor_exit() {
    printf '%s\n' "$upload" "$copy" "$save" "$copy_save" "$edit" | copy_save_editor_cmd
}

copy_save_editor_run() {
    selected_chosen="$(copy_save_editor_exit)"
    case "$selected_chosen" in
        "$copy")
            option_chosen=copy
            "$1"
            ;;
        "$save")
            option_chosen=save
            "$1"
            ;;
        "$copy_save")
            option_chosen=copysave
            "$1"
            ;;
        "$edit")
            option_chosen=edit
            "$1"
            ;;
        "$upload")
            if [[ "$1" == "takescreenshot" ]]; then
                grimblast save "$option_type_screenshot" "$target_file" && upload_screenshot
            elif [[ "$1" == "takescreenshot_timer" ]]; then
                upload_screenshot_timer
            fi
            ;;
        *)
            exit 0
            ;;
    esac
}

timer() {
    if (( countdown > 10 )); then
        notify-send -t 1000 "Taking screenshot in ${countdown} seconds"
        sleep $(( countdown - 10 ))
        countdown=10
    fi
    while (( countdown > 0 )); do
        notify-send -t 1000 "Taking screenshot in ${countdown} seconds"
        countdown=$(( countdown - 1 ))
        sleep 1
    done
}

takescreenshot() {
    sleep 1
    grimblast --notify "$option_chosen" "$option_type_screenshot" "$target_file"
}

takescreenshot_timer() {
    sleep 1
    timer
    sleep 1
    grimblast --notify "$option_chosen" "$option_type_screenshot" "$target_file"
}

run_cmd() {
    if [[ "$1" == '--opt1' ]]; then
        type_screenshot_run
        copy_save_editor_run "takescreenshot"
    elif [[ "$1" == '--opt2' ]]; then
        timer_run
        type_screenshot_run
        copy_save_editor_run "takescreenshot_timer"
    fi
}

chosen="$(run_rofi)"
case "$chosen" in
    "$option_1") run_cmd --opt1 ;;
    "$option_2") run_cmd --opt2 ;;
esac

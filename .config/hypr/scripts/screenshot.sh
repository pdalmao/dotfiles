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

GIF_PID_FILE="${XDG_RUNTIME_DIR:-/tmp}/screenshot_gif.pid"
GIF_TMP_VIDEO="${XDG_RUNTIME_DIR:-/tmp}/screenshot_gif.mkv"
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

toggle_gif_recording() {
    local mode="${1:---upload}"

    if [[ -f "$GIF_PID_FILE" ]]; then
        local rec_pid=""
        IFS= read -r rec_pid < "$GIF_PID_FILE" || true
        rm -f "$GIF_PID_FILE"

        if [[ -n "$rec_pid" ]] && kill -0 "$rec_pid" 2>/dev/null; then
            kill -SIGINT "$rec_pid" 2>/dev/null || true
            for _ in $(seq 1 50); do
                kill -0 "$rec_pid" 2>/dev/null || break
                sleep 0.1
            done

            if [[ ! -s "$GIF_TMP_VIDEO" ]]; then
                rm -f "$GIF_TMP_VIDEO"
                notify-send -t 3000 -h string:x-canonical-private-synchronous:screenshot \
                    "GIF Failed" "No video data captured."
                return 1
            fi

            local gif_file="$screenshot_folder/gif_$(date +%d%m%Y_%H%M%S).gif"
            notify-send -t 4000 -h string:x-canonical-private-synchronous:screenshot \
                "Encoding GIF…" "Optimising palette & uploading"

            if ! ffmpeg -y -v error -i "$GIF_TMP_VIDEO" \
                -vf "fps=15,scale='min(1280,iw)':-2:flags=lanczos,split[s0][s1];[s0]palettegen=stats_mode=diff[p];[s1][p]paletteuse=dither=bayer:bayer_scale=3" \
                -loop 0 "$gif_file"; then
                rm -f "$GIF_TMP_VIDEO" "$gif_file"
                notify-send -t 3000 -h string:x-canonical-private-synchronous:screenshot \
                    "GIF Encode Failed" "Check ffmpeg conversion."
                return 1
            fi

            rm -f "$GIF_TMP_VIDEO"
            paplay /usr/share/sounds/freedesktop/stereo/screen-capture.oga &

            if [[ "$mode" == "--upload" ]]; then
                target_file="$gif_file"
                upload_screenshot
            else
                wl-copy --type "image/gif" < "$gif_file"
                notify-send -t 3000 -i "$gif_file" -h string:x-canonical-private-synchronous:screenshot \
                    "GIF Saved" "$gif_file"
            fi
            return 0
        fi
    fi

    rm -f "$GIF_PID_FILE" "$GIF_TMP_VIDEO"
    local region rec_pid
    region=$(slurp -b "#00000080" -c "#e06c75ff" -w 2) || return 0
    [[ -z "$region" ]] && return 0

    wf-recorder -g "$region" -r 15 -x yuv420p -f "$GIF_TMP_VIDEO" </dev/null >"$GIF_LOG_FILE" 2>&1 &
    rec_pid=$!
    printf '%s\n' "$rec_pid" > "$GIF_PID_FILE"
    disown "$rec_pid" 2>/dev/null || true

    sleep 0.25
    if ! kill -0 "$rec_pid" 2>/dev/null; then
        rm -f "$GIF_PID_FILE" "$GIF_TMP_VIDEO"
        local err_tail
        err_tail=$(tail -n 3 "$GIF_LOG_FILE" 2>/dev/null || true)
        notify-send -t 4000 -h string:x-canonical-private-synchronous:screenshot \
            "GIF Recording Failed" "${err_tail:-wf-recorder exited immediately}"
        return 1
    fi

    notify-send -t 3000 -h string:x-canonical-private-synchronous:screenshot \
        "Recording GIF ●" "Press Ctrl+Shift+Print again to stop & upload"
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

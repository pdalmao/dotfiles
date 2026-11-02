#!/usr/bin/env bash
#                                 __        __ 
#   ___ ___________ ___ ___  ___ / /  ___  / /_
#  (_-</ __/ __/ -_) -_) _ \(_-</ _ \/ _ \/ __/
# /___/\__/_/  \__/\__/_//_/___/_//_/\___/\__/ 
#                                              
# Based on https://github.com/hyprwm/contrib/blob/main/grimblast/screenshot.sh

# -----------------------------------------------------

# Screenshots will be stored in $HOME by default.
# The screenshot will be moved into the screenshot directory

# Add this to ~/.config/user-dirs.dirs to save screenshots in a custom folder:
# XDG_SCREENSHOTS_DIR="$HOME/Screenshots"

prompt='Screenshot'
mesg="DIR: ~/Screenshots"

# API stuff (token loaded from untracked ~/.config/hypr/scripts/.env)
API_UPLOAD_URL="https://images.nointe.rest/api/upload"
API_FILE_FIELD_NAME="sharex"
API_AUTH_TOKEN=""
if [ -f "$HOME/.config/hypr/scripts/.env" ]; then
    source "$HOME/.config/hypr/scripts/.env"
fi

# Screenshot Filename
NAME="screenshot_$(date +%d%m%Y_%H%M%S).jpg"

# Screenshot Folder
screenshot_folder="$HOME/Pictures/screenshots"

# Screenshot Editor
export GRIMBLAST_EDITOR="pinta"

# Example for keybindings
# bind = SUPER, p, exec, grimblast save active
# bind = SUPER SHIFT, p, exec, grimblast save area
# bind = SUPER ALT, p, exec, grimblast save output
# bind = SUPER CTRL, p, exec, grimblast save screen

# Quick instant mode: full screen
take_instant_full() {
    grim "$NAME" && notify-send -t 1000 "Screenshot saved to $screenshot_folder/$NAME" && paplay /usr/share/sounds/freedesktop/stereo/screen-capture.oga
    [[ -f "$HOME/$NAME" && -d "$screenshot_folder" && -w "$screenshot_folder" ]] && mv "$HOME/$NAME" "$screenshot_folder/"
}

# Quick instant mode: area selection
take_instant_area() {
    local pid_picker region

    # freeze screen for region selection
    LD_PRELOAD="$HOME/.local/lib/libhyprpicker_notransform.so" hyprpicker -r -z &
    pid_picker=$!
    trap 'kill "$pid_picker" 2>/dev/null' EXIT
    sleep 0.1

    # user selects region; kill picker on cancel
    region=$(slurp -b "#00000080" -c "#888888ff" -w 1) || exit 0
    [[ -z "$region" ]] && exit 0

    # capture frozen screen, then unfreeze and notify
    if grim -g "$region" "$NAME"; then
        kill "$pid_picker" 2>/dev/null
        trap - EXIT
        notify-send -t 1000 "Screenshot saved to $screenshot_folder/$NAME" && paplay /usr/share/sounds/freedesktop/stereo/screen-capture.oga
        [[ -f "$HOME/$NAME" && -d "$screenshot_folder" && -w "$screenshot_folder" ]] && mv "$HOME/$NAME" "$screenshot_folder/"
    else
        kill "$pid_picker" 2>/dev/null
        trap - EXIT
    fi
}

take_instant_output() {
    # CHANGE: Use 'output' target instead of 'screen'
    grimblast save output "$NAME" && notify-send -t 1000 "Screenshot saved to $screenshot_folder/$NAME" && paplay /usr/share/sounds/freedesktop/stereo/screen-capture.oga
    [[ -f "$HOME/$NAME" && -d "$screenshot_folder" && -w "$screenshot_folder" ]] && mv "$HOME/$NAME" "$screenshot_folder/"
}

# take shots and upload to custom API
upload_screenshot() {
    local uploaded_file="$screenshot_folder/$NAME"
    local SHAREABLE_URL

    # Ensure the file exists before attempting to upload
    if [[ ! -f "$uploaded_file" ]]; then
        notify-send -t 3000 "Upload Failed 🛑" "Screenshot file not found: $uploaded_file"
        return 1
    fi

    notify-send -t 1000 "Uploading Screenshot..."

    # Use curl to send the file.
    # -H "x-api-key: ..." for authentication.
    # -F "sharex=@$uploaded_file" for the form data field.
    # The output is the plain text URL.
    SHAREABLE_URL=$(curl -s -X POST "$API_UPLOAD_URL" \
        -H "x-api-key: $API_AUTH_TOKEN" \
        -F "$API_FILE_FIELD_NAME=@$uploaded_file" \
    )

    # Check if the response looks like a URL (simple check for "http")
    if [[ "$SHAREABLE_URL" == http* ]]; then
        echo "$SHAREABLE_URL" | wl-copy
        notify-send -t 5000 "Upload Successful! 🚀" "URL copied to clipboard:\n$SHAREABLE_URL"
        
        # Optional: Delete the local file after a successful upload
        # rm "$uploaded_file"
    else
        # If the API returns a non-URL response (like "Unauthorized" or "No file found."), 
        # it will be in SHAREABLE_URL, which we can display.
        notify-send -t 5000 "Upload Error ⚠️" "Server Response: $SHAREABLE_URL"
        return 1
    fi
}

# Wrapper function for delayed shots
upload_screenshot_timer() {
    # Handles timer, saves the file
    timer
    grimblast save "$option_type_screenshot" "$NAME"
    # Move the file (as done in your original script)
    [[ -f "$HOME/$NAME" && -d "$screenshot_folder" ]] && mv "$HOME/$NAME" "$screenshot_folder/"
    # Then upload the saved file
    upload_screenshot
}

# Handle instant flags
if [[ "$1" == "--instant" ]]; then
    take_instant_full
    exit 0
elif [[ "$1" == "--instant-area" ]]; then
    take_instant_area
    exit 0
elif [[ "$1" == "--upload-full" ]]; then
    take_instant_output # This captures and saves the file locally
    upload_screenshot # This uploads the saved file
    exit 0
elif [[ "$1" == "--upload-area" ]]; then
    take_instant_area # This captures and saves the file locally
    upload_screenshot # This uploads the saved file
    exit 0
fi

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
#option_time_4="Custom (in seconds)" # Roadmap or someone contribute :)

list_col='1'
list_row='5'

upload='Upload'
copy='Copy'
save='Save'
copy_save='Copy & Save'
edit='Edit'

# Rofi CMD
rofi_cmd() {
    rofi -dmenu -replace -config ~/.config/rofi/config-screenshot.rasi -i -no-show-icons -l 2 -width 30 -p "Take screenshot"
}

# Pass variables to rofi dmenu
run_rofi() {
    echo -e "$option_1\n$option_2" | rofi_cmd
}

####
# Choose Timer
# CMD
timer_cmd() {
    rofi -dmenu -replace -config ~/.config/rofi/config-screenshot.rasi -i -no-show-icons -l 5 -width 30 -p "Choose timer"
}

# Ask for confirmation
timer_exit() {
    echo -e "$option_time_1\n$option_time_2\n$option_time_3\n$option_time_4\n$option_time_5" | timer_cmd
}

# Confirm and execute
timer_run() {
    selected_timer="$(timer_exit)"
    if [[ "$selected_timer" == "$option_time_1" ]]; then
        countdown=5
        ${1}
    elif [[ "$selected_timer" == "$option_time_2" ]]; then
        countdown=10
        ${1}
    elif [[ "$selected_timer" == "$option_time_3" ]]; then
        countdown=20
        ${1}
    elif [[ "$selected_timer" == "$option_time_4" ]]; then
        countdown=30
        ${1}
    elif [[ "$selected_timer" == "$option_time_5" ]]; then
        countdown=60
        ${1}
    else
        exit
    fi
}
###

####
# Chose Screenshot Type
# CMD
type_screenshot_cmd() {
    rofi -dmenu -replace -config ~/.config/rofi/config-screenshot.rasi -i -no-show-icons -l 3 -width 30 -p "Type of screenshot"
}

# Ask for confirmation
type_screenshot_exit() {
    echo -e "$option_capture_1\n$option_capture_2\n$option_capture_3" | type_screenshot_cmd
}

# Confirm and execute
type_screenshot_run() {
    selected_type_screenshot="$(type_screenshot_exit)"
    if [[ "$selected_type_screenshot" == "$option_capture_1" ]]; then
        option_type_screenshot=screen
        ${1}
    elif [[ "$selected_type_screenshot" == "$option_capture_2" ]]; then
        option_type_screenshot=output
        ${1}
    elif [[ "$selected_type_screenshot" == "$option_capture_3" ]]; then
        option_type_screenshot=area
        ${1}
    else
        exit
    fi
}
###

####
# Choose to save or copy photo
# CMD
copy_save_editor_cmd() {
    rofi -dmenu -replace -config ~/.config/rofi/config-screenshot.rasi -i -no-show-icons -l 4 -width 30 -p "How to save"
}

# Ask for confirmation
copy_save_editor_exit() {
    echo -e "$upload\n$copy\n$save\n$copy_save\n$edit" | copy_save_editor_cmd
}

# Confirm and execute
copy_save_editor_run() {
    selected_chosen="$(copy_save_editor_exit)"
    if [[ "$selected_chosen" == "$copy" ]]; then
        option_chosen=copy
        ${1}
    elif [[ "$selected_chosen" == "$save" ]]; then
        option_chosen=save
        ${1}
    elif [[ "$selected_chosen" == "$copy_save" ]]; then
        option_chosen=copysave
        ${1}
    elif [[ "$selected_chosen" == "$edit" ]]; then
        option_chosen=edit
        ${1}
    elif [[ "$selected_chosen" == "$upload" ]]; then
        # When uploading, we MUST save the file first.
        # We need to explicitly check which function ($1) was passed (immediate or delayed)
        if [[ "$1" == "takescreenshot" ]]; then
            # 1. Capture and Save: Since the upload function needs a local file, we manually save it first.
            grimblast save "$option_type_screenshot" "$NAME"
            [[ -f "$HOME/$NAME" && -d "$screenshot_folder" ]] && mv "$HOME/$NAME" "$screenshot_folder/"
            
            # 2. Upload: Run the custom upload script
            upload_screenshot 
        elif [[ "$1" == "takescreenshot_timer" ]]; then
            # The upload_screenshot_timer wrapper handles the countdown, saving, and uploading.
            upload_screenshot_timer 
        fi
    else
        exit
    fi
}
###

timer() {
    if [[ $countdown -gt 10 ]]; then
        notify-send -t 1000 "Taking screenshot in ${countdown} seconds"
        countdown_less_10=$((countdown - 10))
        sleep $countdown_less_10
        countdown=10
    fi
    while [[ $countdown -ne 0 ]]; do
        notify-send -t 1000 "Taking screenshot in ${countdown} seconds"
        countdown=$((countdown - 1))
        sleep 1
    done
}

# take shots
takescreenshot() {
    sleep 1
    grimblast --notify "$option_chosen" "$option_type_screenshot" $NAME
    if [ -f $HOME/$NAME ]; then
        if [ -d $screenshot_folder ]; then
            mv $HOME/$NAME $screenshot_folder/
        fi
    fi
}

takescreenshot_timer() {
    sleep 1
    timer
    sleep 1
    grimblast --notify "$option_chosen" "$option_type_screenshot" $NAME
    if [ -f $HOME/$NAME ]; then
        if [ -d $screenshot_folder ]; then
            mv $HOME/$NAME $screenshot_folder/
        fi
    fi
}

# Execute Command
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

# Actions
chosen="$(run_rofi)"
case ${chosen} in
    $option_1)
        run_cmd --opt1
        ;;
    $option_2)
        run_cmd --opt2
        ;;
esac

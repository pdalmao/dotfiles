#!/usr/bin/env bash
#                         __
#   __ _  ___ _  _____   / /____
#  /  ' \/ _ \ |/ / -_) / __/ _ \
# /_/_/_/\___/___/\__/  \__/\___/
#

log_message() {
    printf '[%(%Y-%m-%d %H:%M:%S)T] %s\n' -1 "$1"
}

target_workspace="${1:-}"
if [[ -z "$target_workspace" || ! "$target_workspace" =~ ^[0-9]+$ ]]; then
    log_message "Error: Valid target workspace ID required"
    exit 1
fi

log_message "Moving all windows on active workspace to workspace $target_workspace"

hyprctl dispatch "function()
    local ws = hl.get_active_workspace()
    if not ws then return end
    for _, w in ipairs(hl.get_workspace_windows(ws)) do
        hl.dispatch(hl.dsp.window.move({ workspace = ${target_workspace}, window = w }))
    end
    hl.dispatch(hl.dsp.focus({ workspace = ${target_workspace} }))
end"

log_message "Switched to workspace $target_workspace"

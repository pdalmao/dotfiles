#!/usr/bin/env bash
#     _    _ _  __ _             _
#    / \  | | |/ _| | ___   __ _| |_
#   / _ \ | | | |_| |/ _ \ / _` | __|
#  / ___ \| | |  _| | (_) | (_| | |_
# /_/   \_\_|_|_| |_|\___/ \__,_|\__|
#

hyprctl dispatch 'function()
    local ws = hl.get_active_workspace()
    if not ws then return end
    local wins = hl.get_workspace_windows(ws)
    local target_float = false
    for _, w in ipairs(wins) do
        if not w.floating then
            target_float = true
            break
        end
    end
    for _, w in ipairs(wins) do
        if w.floating ~= target_float then
            hl.dispatch(hl.dsp.window.float({ window = w }))
        end
    end
end'

notify-send "Windows on this workspace toggled to floating/tiling"

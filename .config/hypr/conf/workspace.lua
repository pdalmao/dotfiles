---@module 'hl'

-- -----------------------------------------------------
-- Workspace Rules & Monitor Pinning
-- -----------------------------------------------------

local features = require("conf.features")

-- DP-1 (Ultrawide Primary): Workspaces 1, 3, 4, 5
hl.workspace_rule({
    workspace = "1",
    monitor   = "DP-1",
    default   = true,
})

-- Workspace 3: Dedicated Gaming Workspace (no shadows, borders, or rounding to maximise GPU frame pacing)
hl.workspace_rule({
    workspace   = "3",
    monitor     = "DP-1",
    decorate    = false,
    no_border   = true,
    no_rounding = true,
    no_shadow   = true,
    gaps_in     = 0,
    gaps_out    = 0,
})

hl.workspace_rule({
    workspace = "4",
    monitor   = "DP-1",
    layout    = features.scrolling_ws4 and "scrolling" or "dwindle",
})

hl.workspace_rule({
    workspace = "5",
    monitor   = "DP-1",
})

-- DP-2 (Vertical Secondary): Workspaces 2 (Comms/Music), 6, 7
-- force_split = 2 enforces vertical stacking (top/bottom) instead of horizontal splitting
hl.workspace_rule({
    workspace = "2",
    monitor   = "DP-2",
    default   = true,
    layout_opts = {
        force_split = 2,
    },
})

hl.workspace_rule({
    workspace = "6",
    monitor   = "DP-2",
    layout_opts = {
        force_split = 2,
    },
})

hl.workspace_rule({
    workspace = "7",
    monitor   = "DP-2",
    layout_opts = {
        force_split = 2,
    },
})

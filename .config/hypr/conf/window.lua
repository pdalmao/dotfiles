---@module 'hl'

-- -----------------------------------------------------
-- General Window Layout, Gaps, and Borders
-- -----------------------------------------------------

local features = require("conf.features")

hl.config({
    general = {
        gaps_in          = 1,
        gaps_out         = 2,
        border_size      = 1,
        layout           = "dwindle",
        resize_on_border = true,
        allow_tearing    = true,
        snap = {
            enabled        = features.floating_snap,
            window_gap     = 10,
            monitor_gap    = 10,
            border_overlap = false,
        },
        col = {
            active_border   = color11,
            inactive_border = color8,
        },
    },
})

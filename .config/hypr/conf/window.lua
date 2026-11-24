---@module 'hl'

-- -----------------------------------------------------
-- General Window Layout, Gaps, and Borders
-- -----------------------------------------------------

hl.config({
    general = {
        gaps_in          = 1,
        gaps_out         = 2,
        border_size      = 1,
        layout           = "dwindle",
        resize_on_border = true,
        allow_tearing    = true,
        col = {
            active_border   = color11,
            inactive_border = color8,
        },
    },
})

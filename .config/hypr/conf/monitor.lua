---@module 'hl'

-- -----------------------------------------------------
-- Monitors
-- -----------------------------------------------------

-- Primary ultrawide monitor (horizontal)
hl.monitor({
    output   = "DP-1",
    mode     = "3440x1440@165.0",
    position = "-3440x900",
    scale    = 1,
    bitdepth = 10,
})

-- Secondary monitor (vertical, rotated 90 degrees counter-clockwise)
hl.monitor({
    output    = "DP-2",
    mode      = "2560x1440@59.95",
    position  = "0x0",
    scale     = 1,
    transform = 1,
})

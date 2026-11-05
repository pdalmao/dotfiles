---@module 'hl'

-- -----------------------------------------------------
-- Workspace Rules
-- -----------------------------------------------------

hl.workspace_rule({
    workspace = "2",
    layout_opts = {
        force_split = 2,
    },
})

-- Workspace 3: Dedicated Gaming Workspace (no shadows, borders, or rounding to maximise GPU frame pacing)
hl.workspace_rule({
    workspace = "3",
    decorate = false,
    no_border = true,
    no_rounding = true,
    no_shadow = true,
    gaps_in = 0,
    gaps_out = 0,
})

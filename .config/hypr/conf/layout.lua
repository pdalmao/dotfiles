---@module 'hl'

-- -----------------------------------------------------
-- Layout & Bind Options
-- -----------------------------------------------------

hl.config({
    dwindle = {
        preserve_split         = true,
        smart_split            = false,
        use_active_for_splits  = true,
        split_width_multiplier = 2.0, -- Multiplies height threshold so windows split top/bottom
    },
    binds = {
        workspace_back_and_forth = false,
        allow_workspace_cycles   = true,
        pass_mouse_when_bound    = false,
        scroll_event_delay       = 0,
    },
})

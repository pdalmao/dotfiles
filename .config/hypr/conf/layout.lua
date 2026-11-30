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
    scrolling = {
        column_width             = 0.55,
        explicit_column_widths   = "0.33, 0.5, 0.66, 1.0",
        fullscreen_on_one_column = false,
        focus_fit_method         = 1,
        follow_focus             = true,
    },
    binds = {
        workspace_back_and_forth = false,
        allow_workspace_cycles   = true,
        pass_mouse_when_bound    = false,
        scroll_event_delay       = 0,
    },
})

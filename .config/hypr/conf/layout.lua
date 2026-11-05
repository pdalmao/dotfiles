---@module 'hl'

-- -----------------------------------------------------
-- Layout & Bind Options
-- -----------------------------------------------------

hl.config({
    dwindle = {
        preserve_split         = true,
        smart_split            = false, -- Disabled so mouse quadrant does not override aspect ratio / force_split
        use_active_for_splits  = true,  -- Split relative to currently focused window rather than mouse position
        split_width_multiplier = 0.5,   -- Lowered to 0.5 to prevent side-by-side splits on portrait/vertical displays
    },
    binds = {
        workspace_back_and_forth = false,
        allow_workspace_cycles   = true,
        pass_mouse_when_bound    = false,
        scroll_event_delay       = 0,
    },
})

---@module 'hl'

-- -----------------------------------------------------
-- Layout & Bind Options
-- -----------------------------------------------------

hl.config({
    dwindle = {
        preserve_split = true,
        smart_split    = true,
    },
    binds = {
        workspace_back_and_forth = false,
        allow_workspace_cycles   = true,
        pass_mouse_when_bound    = false,
        scroll_event_delay       = 0,
    },
})

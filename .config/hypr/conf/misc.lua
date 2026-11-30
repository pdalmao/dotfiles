---@module 'hl'

-- -----------------------------------------------------
-- Miscellaneous, XWayland, Render & Ecosystem
-- -----------------------------------------------------

hl.config({
    misc = {
        disable_hyprland_logo        = true,
        disable_splash_rendering     = true,
        initial_workspace_tracking   = 1,
        animate_mouse_windowdragging = true,
        middle_click_paste           = false,
        mouse_move_enables_dpms      = true,
        key_press_enables_dpms       = true,
        vrr                          = 2, -- Fullscreen Adaptive Sync / FreeSync on games & video
    },
    xwayland = {
        force_zero_scaling   = true,
        use_nearest_neighbor = false,
    },
    render = {
        direct_scanout = 2, -- Optimized (#3): auto direct scanout for fullscreen games (0 = off, 1 = on, 2 = auto/games)
        -- direct_scanout = false, -- Revert (#3): uncomment this line (and comment above) to disable direct scanout
    },
    ecosystem = {
        no_update_news  = true,
        no_donation_nag = true,
    },
})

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
        vrr                          = 0, -- Disabled: both DP-1 & DP-2 currently report vrr_capable=false (re-enable per-monitor in monitor.lua if FreeSync is enabled in OSD)
    },
    xwayland = {
        force_zero_scaling   = true,
        use_nearest_neighbor = false,
    },
    render = {
        direct_scanout = 2, -- Optimized (#3): auto direct scanout for fullscreen games (0 = off, 1 = on, 2 = auto/games)
        -- direct_scanout = false, -- Revert (#3): uncomment this line (and comment above) to disable direct scanout
        cm_auto_hdr    = 0, -- Prevent fullscreen Electron/Chromium apps (e.g. Wootility) from triggering dynamic HDR/wide-gamut switches & black screens
    },
    ecosystem = {
        no_update_news  = true,
        no_donation_nag = true,
    },
})

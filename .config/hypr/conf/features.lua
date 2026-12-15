---@module 'hl'

-- ---------------------------------------------------------------------------
-- Reversible UI & Workflow Feature Toggles
-- Edit directly or toggle from terminal via: hypr-features <feature> [on|off]
-- Revert everything to classic defaults via: hypr-features revert-all
-- ---------------------------------------------------------------------------
return {
    spring_animations = true,      -- 3.1: physics-based spring curves (false = End-4 Beziers)
    blur_variant      = "kawase", -- 3.2: "acrylic" (variant 8) or "kawase" (variant 0)
    window_glow       = true,      -- 3.2: subtle inner glow around windows
    window_wobble     = false,      -- 3.2: physics wobble deformation on drag/resize (testing)
    dim_around_popups = true,      -- 3.3: darken backdrop behind Little Zen, Bitwarden, Rofi/Vicinae
    launcher          = "vicinae", -- 3.4: "vicinae" (auto-falls back to Rofi if not installed) or "rofi"
    notifications     = "swaync",  -- 3.5: "swaync" (auto-falls back to Mako if not installed) or "mako"
    recorder          = "gsr",     -- 3.6: "gsr" (gpu-screen-recorder, auto-falls back to OBS) or "obs"
    shell             = "quickshell", -- 3.7: "waybar" (Waybar + SwayNC) or "quickshell" (Quickshell all-in-one)
    scrolling_ws4     = true,      -- 4.1: Niri-style scrolling tape layout on Workspace 4 (testing)
    floating_snap     = true,      -- 4.3: magnetic edge snapping for floating windows (testing)
}

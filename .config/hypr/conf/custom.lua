---@module 'hl'

-- -----------------------------------------------------
-- Custom Overrides & Experimental Settings
-- -----------------------------------------------------

-- Middle-Click Windows-Style Autoscroll:
-- - Direct activation: middle-clicking on any scrollable window starts scrolling
-- - Distance from anchor controls speed, moving pointer sets direction
-- - Click any button or move the scroll wheel to exit
-- - Shortcut: SUPER + A toggles autoscroll mode on / off
--
-- Rollback instructions:
-- 1. To temporarily disable: press SUPER + A or run:
--    hyprctl plugin unload ~/.config/hypr/plugins/hypr-autoscroll.so
-- 2. To permanently remove: remove the plugin load line from conf/autostart.lua
hl.config({
    plugin = {
        hypr_autoscroll = {
            enabled = true,
            direct_activation = true,
            dead_zone = 15.0,
            sensitivity = 0.11,
            acceleration = 1.45,
            max_speed = 3000.0,
        },
    },
})

-- Optional hyprscrolling plugin example:
-- hl.plugin("hyprscrolling", function()
--     column_width = 0.5,
--     fullscreen_on_one_column = true,
--     focus_fit_method = 1,
-- end)

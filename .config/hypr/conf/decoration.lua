---@module 'hl'

-- -----------------------------------------------------
-- Window Decoration
-- -----------------------------------------------------

hl.config({
    decoration = {
        rounding = 10,
        active_opacity = 1.0,
        inactive_opacity = 0.9,
        fullscreen_opacity = 1.0,
        blur = {
            enabled = true,
            size = 10,   -- Optimized (#4): was 12
            passes = 3, -- Optimized (#4): was 4 (~40% less GPU shader load)
            new_optimizations = true,
            ignore_opacity = true,
            xray = true,
        },
        shadow = {
            enabled = true,
            range = 10,
            render_power = 2,
            color = "0x33000000",
        },
    },
})

hl.layer_rule({
    match = {
        namespace = "waybar",
    },
    blur = true,
})

hl.layer_rule({
    match = {
        namespace = "rofi",
    },
    blur = true,
    ignore_alpha = 0.5,
    no_anim = true,
})

hl.layer_rule({
    match = {
        namespace = "wlogout",
    },
    blur = true,
})

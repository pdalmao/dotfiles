---@module 'hl'

-- -----------------------------------------------------
-- Window Decoration
-- -----------------------------------------------------

hl.config({
    decoration = {
        rounding = 10,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        fullscreen_opacity = 1.0,
        blur = {
            enabled = true,
            size = 10,
            passes = 3,
            brightness = 0.82,
            new_optimizations = true,
            ignore_opacity = false,
            xray = false,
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

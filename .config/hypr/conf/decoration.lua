---@module 'hl'

-- -----------------------------------------------------
-- Window Decoration (Acrylic Blur, Glow, Wobble & Dimming)
-- -----------------------------------------------------

local features = require("conf.features")
local blur_variants = {
    kawase = 0,
    frost = 1,
    acrylic = 8,
    aurora = 9,
    haze = 10,
}

hl.config({
    decoration = {
        rounding = 10,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        fullscreen_opacity = 1.0,
        dim_around = features.dim_around_popups and 0.35 or 0.0,
        blur = {
            enabled = true,
            variant = blur_variants[features.blur_variant] or 0,
            size = 10,
            passes = 3,
            brightness = 0.82,
            new_optimizations = true,
            ignore_opacity = false,
            xray = false,
            acrylic = {
                refraction = 6,
                bulb = 12,
                clarity = 0.25,
                aberration = 0.04,
                tint = "0x18000000",
            },
        },
        shadow = {
            enabled = true,
            range = 10,
            render_power = 2,
            color = "0x33000000",
        },
        glow = {
            enabled = features.window_glow,
            range = 12,
            render_power = 3,
            color = color11,
            color_inactive = "0x00000000",
        },
        wobble = {
            enabled = features.window_wobble,
            stiffness = 220,
            damping = 18,
            mass = 1.0,
            intensity = 0.6,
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
    dim_around = features.dim_around_popups,
})

hl.layer_rule({
    match = {
        namespace = "^(vicinae.*)$",
    },
    blur = true,
    ignore_alpha = 0.3,
    dim_around = false,
})

hl.layer_rule({
    match = {
        namespace = "wlogout",
    },
    blur = true,
})

hl.layer_rule({
    match = {
        namespace = "^(swaync-control-center|swaync-notification-window)$",
    },
    blur = true,
    ignore_alpha = 0.5,
    animation = "slide right",
})

hl.layer_rule({
    match = {
        namespace = "^quickshell-(bar|control|popup|toast|osd|power)$",
    },
    blur = true,
    ignore_alpha = 0.5,
})

hl.layer_rule({
    match = {
        namespace = "^quickshell-backdrop$",
    },
    no_anim = true,
})

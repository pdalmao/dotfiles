---@module 'hl'

-- -----------------------------------------------------
-- Animations (Spring & End-4 Beziers)
-- -----------------------------------------------------

local features = require("conf.features")

hl.config({
    animations = {
        enabled = true,
    },
})

-- Physics-based spring curves (Hyprland 0.57+)
hl.curve("spring_snappy", { type = "spring", mass = 1.0, stiffness = 360, damping = 28 })
hl.curve("spring_smooth", { type = "spring", mass = 1.0, stiffness = 240, damping = 24 })
hl.curve("spring_ws",     { type = "spring", mass = 1.0, stiffness = 300, damping = 30 })

-- Classic End-4 Bezier curves (used when spring_animations = false or for exit fades)
hl.curve("linear",        { type = "bezier", points = { { 0, 0 },       { 1, 1 } } })
hl.curve("md3_standard",  { type = "bezier", points = { { 0.2, 0 },     { 0, 1 } } })
hl.curve("md3_decel",     { type = "bezier", points = { { 0.05, 0.7 },  { 0.1, 1 } } })
hl.curve("md3_accel",     { type = "bezier", points = { { 0.3, 0 },     { 0.8, 0.15 } } })
hl.curve("overshot",      { type = "bezier", points = { { 0.05, 0.9 },  { 0.1, 1.1 } } })
hl.curve("crazyshot",     { type = "bezier", points = { { 0.1, 1.5 },   { 0.76, 0.92 } } })
hl.curve("hyprnostretch", { type = "bezier", points = { { 0.05, 0.9 },  { 0.1, 1.0 } } })
hl.curve("menu_decel",    { type = "bezier", points = { { 0.1, 1 },     { 0, 1 } } })
hl.curve("menu_accel",    { type = "bezier", points = { { 0.38, 0.04 }, { 1, 0.07 } } })
hl.curve("easeInOutCirc", { type = "bezier", points = { { 0.85, 0 },    { 0.15, 1 } } })
hl.curve("easeOutCirc",   { type = "bezier", points = { { 0, 0.55 },    { 0.45, 1 } } })
hl.curve("easeOutExpo",   { type = "bezier", points = { { 0.16, 1 },    { 0.3, 1 } } })
hl.curve("softAcDecel",   { type = "bezier", points = { { 0.26, 0.26 }, { 0.15, 1 } } })
hl.curve("md2",           { type = "bezier", points = { { 0.4, 0 },     { 0.2, 1 } } })

if features.spring_animations then
    hl.animation({ leaf = "windows",          enabled = true, speed = 4.2, spring = "spring_snappy", style = "popin 80%" })
    hl.animation({ leaf = "windowsIn",        enabled = true, speed = 4.0, spring = "spring_snappy", style = "popin 80%" })
    hl.animation({ leaf = "windowsOut",       enabled = true, speed = 3.0, bezier = "md3_accel",     style = "popin 75%" })
    hl.animation({ leaf = "border",           enabled = true, speed = 8.0, bezier = "md3_decel" })
    hl.animation({ leaf = "fade",             enabled = true, speed = 3.5, bezier = "md3_decel" })
    hl.animation({ leaf = "layersIn",         enabled = true, speed = 4.0, spring = "spring_snappy", style = "popin 88%" })
    hl.animation({ leaf = "layersOut",        enabled = true, speed = 2.0, bezier = "menu_accel" })
    hl.animation({ leaf = "fadeLayersIn",     enabled = true, speed = 2.5, bezier = "menu_decel" })
    hl.animation({ leaf = "fadeLayersOut",    enabled = true, speed = 4.5, bezier = "menu_accel" })
    hl.animation({ leaf = "workspaces",       enabled = true, speed = 6.0, spring = "spring_ws",     style = "slide" })
    hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4.0, spring = "spring_smooth", style = "slidevert" })
else
    hl.animation({ leaf = "windows",          enabled = true, speed = 3,   bezier = "md3_decel",     style = "popin 60%" })
    hl.animation({ leaf = "windowsIn",        enabled = true, speed = 3,   bezier = "md3_decel",     style = "popin 60%" })
    hl.animation({ leaf = "windowsOut",       enabled = true, speed = 3,   bezier = "md3_accel",     style = "popin 60%" })
    hl.animation({ leaf = "border",           enabled = true, speed = 10,  bezier = "default" })
    hl.animation({ leaf = "fade",             enabled = true, speed = 3,   bezier = "md3_decel" })
    hl.animation({ leaf = "layersIn",         enabled = true, speed = 3,   bezier = "menu_decel",    style = "slide" })
    hl.animation({ leaf = "layersOut",        enabled = true, speed = 1.6, bezier = "menu_accel" })
    hl.animation({ leaf = "fadeLayersIn",     enabled = true, speed = 2,   bezier = "menu_decel" })
    hl.animation({ leaf = "fadeLayersOut",    enabled = true, speed = 4.5, bezier = "menu_accel" })
    hl.animation({ leaf = "workspaces",       enabled = true, speed = 7,   bezier = "menu_decel",    style = "slide" })
    hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3,   bezier = "md3_decel",     style = "slidevert" })
end

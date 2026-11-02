---@module 'hl'

-- -----------------------------------------------------
-- Input & Keyboard
-- -----------------------------------------------------

hl.config({
    input = {
        kb_layout          = "gb_accents",
        numlock_by_default = true,
        follow_mouse       = 1,
        mouse_refocus      = false,
        force_no_accel     = 1,
        sensitivity        = -0.5, -- Pointer speed: -1.0 to 1.0 (0 = no modification)
    },
})

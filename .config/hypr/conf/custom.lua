---@module 'hl'

-- -----------------------------------------------------
-- Custom Overrides & Experimental Settings
-- -----------------------------------------------------

-- Optional hyprscrolling plugin example:
-- hl.plugin("hyprscrolling", function()
--     column_width = 0.5,
--     fullscreen_on_one_column = true,
--     focus_fit_method = 1,
-- end)

-- Dynamically ensure browser extension popups (e.g. Bitwarden in Zen Browser) float when their title loads
local function ensure_extension_float(win)
    if not win then return end
    local title = win.title or ""
    local class = win.class or ""
    if (class:match("^zen") or class:match("^firefox")) and (title:match("^Extension:") or title:match("Bitwarden Password Manager")) then
        if not win.floating then
            hl.dispatch(hl.dsp.window.float({ window = "address:" .. win.address }))
        end
    end
end

hl.on("window.title", ensure_extension_float)
hl.on("window.open", ensure_extension_float)

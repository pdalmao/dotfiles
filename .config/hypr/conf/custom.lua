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

-- Dynamically ensure browser extension popups (especially Bitwarden sign-in/popout windows,
-- whose initialTitle starts as "Zen Browser" before <title>Bitwarden</title> loads) untile,
-- resize to Bitwarden's native 480x630 popup size, and centre cleanly without affecting normal windows.
local newly_opened_browser_windows = {}
local handled_extension_popups = {}

local function is_unambiguous_extension_popup(title)
    return title:match("^Extension:") ~= nil
        or title:match("Bitwarden Password Manager") ~= nil
end

local function is_bitwarden_popup_title(title)
    return title == "Bitwarden"
        or title:match("^Bitwarden — ") ~= nil
        or title:match("^Bitwarden %- ") ~= nil
        or title:match("Bitwarden Password Manager") ~= nil
        or title:match("^Extension: %(Bitwarden") ~= nil
end

local function apply_extension_popup_geometry(win, is_bitwarden)
    local addr_sel = "address:" .. win.address
    if win.fullscreen and win.fullscreen ~= 0 then
        hl.dispatch(hl.dsp.window.fullscreen({ action = "unset", window = addr_sel }))
    end
    if not win.floating then
        hl.dispatch(hl.dsp.window.float({ action = "set", window = addr_sel }))
    end
    if is_bitwarden then
        hl.dispatch(hl.dsp.window.resize({ x = 480, y = 630, window = addr_sel }))
    end
    hl.dispatch(hl.dsp.focus({ window = addr_sel }))
    hl.dispatch(hl.dsp.window.center())
end

hl.on("window.open", function(win)
    if not win or not win.mapped or not win.address then return end
    local class = win.class or ""
    if not (class:match("^zen") or class:match("^firefox")) then return end

    local title = win.title or ""
    local ititle = win.initial_title or ""
    if is_bitwarden_popup_title(title) or is_bitwarden_popup_title(ititle) then
        handled_extension_popups[win.address] = true
        apply_extension_popup_geometry(win, true)
        return
    end
    if is_unambiguous_extension_popup(title) or is_unambiguous_extension_popup(ititle) then
        handled_extension_popups[win.address] = true
        apply_extension_popup_geometry(win, false)
        return
    end

    -- Track brand-new browser windows briefly until their initial document <title> resolves
    if ititle == "" or ititle == "Zen Browser" or ititle == "Mozilla Firefox" then
        local addr = win.address
        newly_opened_browser_windows[addr] = true
        hl.timer(function()
            newly_opened_browser_windows[addr] = nil
        end, { timeout = 3000, type = "oneshot" })
    end
end)

hl.on("window.title", function(win)
    if not win or not win.mapped or not win.address then return end
    if handled_extension_popups[win.address] then return end

    local class = win.class or ""
    if not (class:match("^zen") or class:match("^firefox")) then return end

    local title = win.title or ""
    local is_new = newly_opened_browser_windows[win.address] == true

    if is_unambiguous_extension_popup(title) or (is_new and is_bitwarden_popup_title(title)) then
        handled_extension_popups[win.address] = true
        newly_opened_browser_windows[win.address] = nil
        apply_extension_popup_geometry(win, is_bitwarden_popup_title(title))
    elseif is_new and title ~= "" and title ~= "Zen Browser" and title ~= "Mozilla Firefox" and not title:match("^moz%-extension://") then
        -- Resolved to a regular webpage/tab title; never treat this browser window as a popup later
        newly_opened_browser_windows[win.address] = nil
    end
end)

local function cleanup_extension_popup_tracking(win)
    if win and win.address then
        newly_opened_browser_windows[win.address] = nil
        handled_extension_popups[win.address] = nil
    end
end

hl.on("window.close", cleanup_extension_popup_tracking)
hl.on("window.destroy", cleanup_extension_popup_tracking)

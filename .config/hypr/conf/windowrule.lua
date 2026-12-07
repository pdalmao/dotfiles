---@module 'hl'

-- -----------------------------------------------------
-- Layer and Window Rules
-- -----------------------------------------------------

local features = require("conf.features")

-- Disable layer animations on screenshot freeze & region selection overlays
hl.layer_rule({
    match = {
        namespace = "hyprpicker",
    },
    no_anim = true,
})

hl.layer_rule({
    match = {
        namespace = "selection",
    },
    no_anim = true,
})

-- Browser tiling rules
hl.window_rule({
    name  = "tile_microsoft_edge",
    match = {
        class = "^(Microsoft-edge)$",
    },
    tile = true,
})

hl.window_rule({
    name  = "tile_brave",
    match = {
        class = "^(Brave-browser)$",
    },
    tile = true,
})

hl.window_rule({
    name  = "tile_chromium",
    match = {
        class = "^(Chromium)$",
    },
    tile = true,
})

-- Browser extension popups (e.g. Bitwarden in Zen Browser / Firefox)
hl.window_rule({
    name  = "browser_extension_popups",
    match = {
        class = "^(zen.*|firefox.*)$",
        title = "^(Extension:.*)$",
    },
    float          = true,
    center         = true,
    suppress_event = "maximize",
    dim_around     = features.dim_around_popups,
})

hl.window_rule({
    name  = "bitwarden_extension_popups",
    match = {
        class = "^(zen.*|firefox.*)$",
        title = "^(Bitwarden( — (Zen Browser|Mozilla Firefox))?|.*Bitwarden Password Manager.*)$",
    },
    float          = true,
    size           = { 480, 630 },
    center         = true,
    suppress_event = "maximize",
    dim_around     = features.dim_around_popups,
})

-- Zen Browser "Little Zen" spotlight searchbar & mini-browser (Alt+L)
-- Suppress GTK/Firefox's persisted main-window maximize request so Little Zen stays a centred 680x66 searchbar.
hl.window_rule({
    name  = "zen_little_window_initial",
    match = {
        class         = "^(zen.*)$",
        initial_title = "^(Little Zen)$",
    },
    float          = true,
    center         = true,
    suppress_event = "maximize",
    dim_around     = features.dim_around_popups,
})

hl.window_rule({
    name  = "zen_little_window_active",
    match = {
        class = "^(zen.*)$",
        title = "^(.* — )?Little Zen$",
    },
    float          = true,
    suppress_event = "maximize",
    dim_around     = features.dim_around_popups,
})

local expanded_little_zen = {}

hl.on("window.open", function(w)
    if not w or not w.mapped or not w.address then
        return
    end
    local cls = w.class or ""
    local ititle = w.initial_title or ""
    local title = w.title or ""
    local addr_sel = "address:" .. w.address

    if cls:match("^zen") and (ititle == "Little Zen" or title:match("Little Zen$")) then
        local active_ws = hl.get_active_workspace()
        if active_ws and active_ws.id and w.workspace and w.workspace.id ~= active_ws.id then
            hl.dispatch(hl.dsp.window.move({ workspace = active_ws.id, window = addr_sel }))
        end
        if w.fullscreen and w.fullscreen ~= 0 then
            hl.dispatch(hl.dsp.window.fullscreen({ action = "unset", window = addr_sel }))
        end
        if not w.floating then
            hl.dispatch(hl.dsp.window.float({ window = addr_sel }))
        end
        hl.dispatch(hl.dsp.focus({ window = addr_sel }))
        hl.dispatch(hl.dsp.window.center())
    elseif cls:match("^zen") and _G.pending_little_zen_launch then
        _G.pending_little_zen_launch = false
        hl.timer(function()
            hl.dispatch(hl.dsp.send_shortcut({ mods = "ALT", key = "l", window = addr_sel }))
        end, { timeout = 800, type = "oneshot" })
    end
end)

hl.on("window.title", function(w)
    if not w or not w.mapped or not w.address then
        return
    end
    local cls = w.class or ""
    local title = w.title or ""
    -- Re-centre once when Little Zen expands from its 680x66 URL bar to a 1200x800 page window
    if cls:match("^zen") and title:match(" — Little Zen$") and not expanded_little_zen[w.address] then
        expanded_little_zen[w.address] = true
        local addr = w.address
        hl.timer(function()
            local cur = hl.get_active_window()
            if cur and cur.address == addr and cur.floating then
                hl.dispatch(hl.dsp.window.center())
            end
        end, { timeout = 80, type = "oneshot" })
    end
end)

local function cleanup_little_zen_tracking(w)
    if w and w.address then
        expanded_little_zen[w.address] = nil
    end
end

hl.on("window.close", cleanup_little_zen_tracking)
hl.on("window.destroy", cleanup_little_zen_tracking)

-- Bitwarden desktop application floating
hl.window_rule({
    name  = "float_bitwarden_app",
    match = {
        class = "^([Bb]itwarden)$",
    },
    float = true,
    size = { 1000, 700 },
})

-- Vicinae launcher (centred with dimming) vs clipboard history (right-side without dimming)
hl.window_rule({
    name  = "vicinae_base",
    match = {
        class = "(?i)^(.*vicinae.*)$",
    },
    float          = true,
    pin            = true,
    stay_focused   = true,
    border_size    = 0,
    suppress_event = "maximize",
})

local vicinae_launcher_rule = hl.window_rule({
    name  = "vicinae_launcher_rule",
    match = {
        class = "(?i)^(.*vicinae.*)$",
    },
    center     = true,
    dim_around = features.dim_around_popups,
    enabled    = true,
})

local vicinae_clipboard_rule = hl.window_rule({
    name  = "vicinae_clipboard_rule",
    match = {
        class = "(?i)^(.*vicinae.*)$",
    },
    move       = { "((monitor_w-window_w-24))", "64" },
    dim_around = false,
    enabled    = false,
})

_G.vicinae_mode = "launcher"
function _G.set_vicinae_mode(mode)
    local is_side = (mode == "clipboard" or mode == "emoji")
    _G.vicinae_mode = is_side and mode or "launcher"
    vicinae_launcher_rule:set_enabled(not is_side)
    vicinae_clipboard_rule:set_enabled(is_side)
end

-- Floating utility windows
hl.window_rule({
    name  = "float_pavucontrol",
    match = {
        class = "(.*org.pulseaudio.pavucontrol.*)",
    },
    float = true,
    size = { 700, 600 },
    center = true,
    pin = true,
})

hl.window_rule({
    name  = "float_waypaper",
    match = {
        class = "(.*waypaper.*)",
    },
    float = true,
    size = { 900, 700 },
    center = true,
    pin = true,
})

hl.window_rule({
    name  = "float_blueman",
    match = {
        class = "blueman-manager",
    },
    float = true,
    size = { 800, 600 },
    center = true,
})

hl.window_rule({
    name  = "float_nm_connection_editor",
    match = {
        class = "^(nm-connection-editor)$",
    },
    float = true,
})

hl.window_rule({
    name  = "float_qalculate",
    match = {
        class = "^(qalculate-gtk)$",
    },
    float = true,
})

hl.window_rule({
    name  = "float_gnome_calculator",
    match = {
        class = "(org.gnome.Calculator)",
    },
    float = true,
    size = { 700, 600 },
    center = true,
})

hl.window_rule({
    name  = "float_nwg_look",
    match = {
        class = "nwg-look",
    },
    float = true,
    size = { 700, 600 },
    move = { "((monitor_w*0.1))", "((monitor_h*0.2))" },
    pin = true,
})

hl.window_rule({
    name  = "float_nwg_displays",
    match = {
        class = "nwg-displays",
    },
    float = true,
    size = { 900, 600 },
    move = { "((monitor_w*0.1))", "((monitor_h*0.2))" },
    pin = true,
})

hl.window_rule({
    name  = "float_missioncenter",
    match = {
        class = "(io.missioncenter.MissionCenter)",
    },
    float = true,
    pin = true,
    center = true,
    size = { 900, 600 },
})

hl.window_rule({
    name  = "float_missioncenter_prefs",
    match = {
        class = "(missioncenter)",
        title = "^(Preferences)$",
    },
    float = true,
    pin = true,
    center = true,
})

hl.window_rule({
    name  = "float_share_picker",
    match = {
        class = "(hyprland-share-picker)",
    },
    float = true,
    pin = true,
    center = true,
    size = { 600, 400 },
})

hl.window_rule({
    name  = "float_dotfiles_floating",
    match = {
        class = "(dotfiles-floating)",
    },
    float = true,
    size = { 1000, 700 },
    center = true,
})

hl.window_rule({
    name  = "float_gtk_file_dialog",
    match = {
        class = "xdg-desktop-portal-gtk",
        title = "^(Open.*Files?|Save.*Files?|All Files|Save)",
    },
    float = true,
    center = true,
})

hl.window_rule({
    name  = "float_pip",
    match = {
        class = "^(Picture-in-Picture)$",
    },
    float = true,
    pin = true,
    move = { "((monitor_w*0.695))", "((monitor_h*0.04))" },
})

hl.window_rule({
    name  = "fullscreen_window_class",
    match = {
        class = ".*window.*",
    },
    fullscreen = true,
    idle_inhibit = "fullscreen",
})

-- XWayland / DaVinci Resolve
hl.window_rule({
    name  = "no_blur_resolve",
    match = {
        class = "^(\\bresolve\\b)",
        xwayland = 1,
    },
    no_blur = true,
})

-- Steam & Gaming rules
local LAUNCHER_SPLASH_REGEX = "(?i)^(.*(launcher|splash|easy anti-cheat|battleye|crash|updater|patcher|setup|install|configuration|redistributable|vcredist|directx|mod manager|bepinex|error|warning|fatal).*|)$"
local TINY_STANDUP_CLASS = "(?i)^(Tiny Standup|TinyStandup|org\\.godotengine\\.Tiny.*|steam_app_5481150)$"

local function is_desktop_companion(w)
    if not w then
        return false
    end
    local cls = string.lower(w.class or "")
    local icls = string.lower(w.initial_class or "")
    return cls == "tiny standup" or icls == "tiny standup"
        or cls == "tinystandup" or icls == "tinystandup"
        or cls:match("^org%.godotengine%.tiny") ~= nil or icls:match("^org%.godotengine%.tiny") ~= nil
        or cls == "steam_app_5481150" or icls == "steam_app_5481150"
end

-- Modal dialogs should always float where the app positions them
hl.window_rule({
    name  = "float_modal_dialogs",
    match = {
        modal = true,
    },
    float = true,
})

hl.window_rule({
    name  = "float_steam_subwindows",
    match = {
        class = "^(steam)$",
        title = "negative:^(Steam)$",
    },
    float = true,
})

-- Base rule for all Steam/Proton apps & Gamescope:
-- - Pins to Workspace 3 (DP-1)
-- - force_rgbx + opaque + no_blur fixes broken alpha=0 WPF/Wine backgrounds (e.g. Arma 3 Launcher)
hl.window_rule({
    name  = "workspace_3_steam_base",
    match = {
        class = "(?i)^(steam_app_.*|gamescope|.*flightsimulator.*)$",
    },
    workspace        = 3,
    monitor          = "DP-1",
    force_rgbx       = true,
    opaque           = true,
    no_blur          = true,
    render_unfocused = true,
})

hl.window_rule({
    name  = "workspace_3_games_initial_base",
    match = {
        initial_class = "(?i)^(steam_app_.*|gamescope|.*flightsimulator.*)$",
    },
    workspace        = 3,
    monitor          = "DP-1",
    force_rgbx       = true,
    opaque           = true,
    no_blur          = true,
    render_unfocused = true,
})

-- Actual games (non-launcher / non-splash titles) run in true fullscreen on Workspace 3
hl.window_rule({
    name  = "fullscreen_steam_games",
    match = {
        class = "(?i)^(steam_app_.*|gamescope|.*flightsimulator.*)$",
        title = "negative:" .. LAUNCHER_SPLASH_REGEX,
    },
    fullscreen = true,
})

-- Launchers, anti-cheat splash screens, updaters, tooltips, and setup/error popups open floating at their requested position
hl.window_rule({
    name  = "float_steam_launchers_and_splashes",
    match = {
        class = "^(steam_app_.*)$",
        title = LAUNCHER_SPLASH_REGEX,
    },
    float      = true,
    fullscreen = false,
})

-- Standalone Wine/Proton & third-party game launchers / companions (Battle.net, Paradox, Larian, EA, Ubisoft, Rockstar, BeyondATC)
hl.window_rule({
    name  = "float_standalone_game_launchers",
    match = {
        class = "(?i)^(.*(battle\\.net|world of warcraft launcher|paradox launcher|larianlauncher|redlauncher|upc\\.exe|eadesktop|rockstar|beyondatc).*)$",
    },
    float      = true,
    force_rgbx = true,
    opaque     = true,
    no_blur    = true,
})

-- Tiny Standup desktop companion (AppID 5481150, Godot 4.6): borderless, transparent, pinned overlay across workspaces
for _, spec in ipairs({
    { name = "tiny_standup_companion",  title = "^(Tiny Standup)$",          companion = true },
    { name = "tiny_standup_subwindows", title = "negative:^(Tiny Standup)$", companion = false },
}) do
    hl.window_rule({
        name             = spec.name,
        match            = {
            class = TINY_STANDUP_CLASS,
            title = spec.title,
        },
        float            = true,
        pin              = spec.companion or nil,
        fullscreen       = false,
        no_blur          = true,
        no_shadow        = true,
        no_glow          = true,
        no_dim           = true,
        no_anim          = spec.companion or nil,
        border_size      = 0,
        rounding         = 0,
        opaque           = false,
        force_rgbx       = false,
        no_initial_focus = spec.companion or nil,
        allows_input     = (not spec.companion) or nil,
        render_unfocused = true,
        suppress_event   = "maximize fullscreen",
    })
end

hl.window_rule({
    name  = "tiny_standup_wayland_pos",
    match = {
        class    = TINY_STANDUP_CLASS,
        title    = "^(Tiny Standup)$",
        xwayland = 0,
    },
    monitor = "DP-1",
    move    = { "((monitor_w-window_w-24))", "((monitor_h-window_h-24))" },
})

local function clamp_num(v, lo, hi)
    if hi < lo then
        return lo
    end
    return math.max(lo, math.min(hi, v))
end

local function place_tiny_standup_subwindow(addr)
    local sub, main_w = nil, nil
    for _, c in ipairs(hl.get_windows()) do
        if c.address == addr then
            sub = c
        elseif is_desktop_companion(c) and c.title == "Tiny Standup" then
            main_w = c
        end
    end
    if not sub or not sub.mapped or not sub.size or not main_w or not main_w.at or not main_w.size then
        return
    end
    local mon = main_w.monitor
    if not mon then
        return
    end

    local addr_sel = "address:" .. addr
    if sub.pinned then
        hl.dispatch(hl.dsp.window.pin({ window = addr_sel }))
    end
    local ws = mon.active_workspace or main_w.workspace
    if ws and ws.id then
        hl.dispatch(hl.dsp.window.move({ workspace = ws.id, silent = true, window = addr_sel }))
    end

    local rot = ((mon.transform or 0) % 2 == 1)
    local mw = rot and mon.height or mon.width
    local mh = rot and mon.width or mon.height
    local main_x, main_y = main_w.at.x, main_w.at.y
    local main_w_px, main_h_px = main_w.size.x, main_w.size.y
    local sub_w, sub_h = sub.size.x, sub.size.y

    local tx = clamp_num(
        main_x + math.floor((main_w_px - sub_w) / 2),
        mon.x + 12,
        mon.x + mw - sub_w - 12
    )
    local ty = main_y - sub_h - 12
    if ty < mon.y + 42 then
        ty = main_y + main_h_px + 12
    end
    ty = clamp_num(ty, mon.y + 42, mon.y + mh - sub_h - 12)

    hl.dispatch(hl.dsp.window.move({ x = tx, y = ty, exact = true, window = addr_sel }))
    hl.dispatch(hl.dsp.window.bring_to_top())
end

hl.on("window.open", function(w)
    if not w or not w.mapped or not w.address then
        return
    end
    if is_desktop_companion(w) and (w.title or "") ~= "Tiny Standup" then
        local addr = w.address
        place_tiny_standup_subwindow(addr)
        -- Re-anchor once after Godot/XWayland finishes its own initial XMoveWindow
        hl.timer(function()
            place_tiny_standup_subwindow(addr)
        end, { timeout = 60, type = "oneshot" })
    end
end)

-- Dynamic Lua hook for Wine/Proton windows that change their title after opening:
-- 1. Demotes windows whose title updates to a launcher/splash/anti-cheat window into floating mode (preserving app coordinates so tooltips/menus stay under cursor).
-- 2. Promotes real game windows (whose title started blank during init and updated to the game title) to fullscreen.
local function is_launcher_or_splash_title(title)
    if not title or title == "" then
        return true
    end
    local t = string.lower(title)
    local keywords = {
        "launcher", "splash", "easy anti-cheat", "battleye", "crash",
        "updater", "patcher", "setup", "install", "configuration",
        "redistributable", "vcredist", "directx", "mod manager",
        "bepinex", "error", "warning", "fatal",
    }
    for _, kw in ipairs(keywords) do
        if string.find(t, kw, 1, true) then
            return true
        end
    end
    return false
end

local handled_game_windows = {}
local handled_launcher_windows = {}
local fullscreen_games = {}
local auto_gamemode_active = false

local function is_fullscreen_game(w)
    if not w or not w.mapped or not w.fullscreen or w.fullscreen == 0 or is_desktop_companion(w) then
        return false
    end
    local cls = string.lower(w.class or "")
    local icls = string.lower(w.initial_class or "")
    local is_game_class = cls:match("^steam_app_")
        or icls:match("^steam_app_")
        or cls == "gamescope"
        or icls == "gamescope"
        or cls:match("flightsimulator")
    return is_game_class and not is_launcher_or_splash_title(w.title)
end

local gamemode_opaque_rule = hl.window_rule({
    name  = "gamemode_force_opaque",
    match = {
        class = "negative:" .. TINY_STANDUP_CLASS,
    },
    opaque     = true,
    force_rgbx = true,
    enabled    = false,
})

function _G.set_gamemode(enabled)
    if enabled then
        gamemode_opaque_rule:set_enabled(true)
        hl.config({
            animations = { enabled = false },
            decoration = {
                rounding = 0,
                shadow   = { enabled = false },
                blur     = { enabled = false },
                glow     = { enabled = false },
                wobble   = { enabled = false },
            },
            general = {
                gaps_in     = 0,
                gaps_out    = 0,
                border_size = 1,
            },
        })
        hl.exec_scheduled_prop_refresh_immediately()
        hl.exec_cmd("powerprofilesctl set performance >/dev/null 2>&1 || true")
        hl.exec_cmd("[ \"$(~/.config/hypr/scripts/replay-ctl.sh backend)\" = \"obs\" ] && (obs-cmd replay start >/dev/null 2>&1; pkill -USR2 -f '[o]bs-replay.py' >/dev/null 2>&1 || true) || true")
    else
        gamemode_opaque_rule:set_enabled(false)
        hl.exec_cmd("powerprofilesctl set balanced >/dev/null 2>&1 || true")
        hl.exec_cmd("[ \"$(~/.config/hypr/scripts/replay-ctl.sh backend)\" = \"obs\" ] && (obs-cmd replay stop >/dev/null 2>&1; pkill -USR2 -f '[o]bs-replay.py' >/dev/null 2>&1 || true) || true")
        hl.dispatch(hl.dsp.reload_config())
    end
end

local function refresh_auto_gamemode(w)
    if not w or not w.address then
        return
    end
    if is_fullscreen_game(w) then
        fullscreen_games[w.address] = true
    else
        fullscreen_games[w.address] = nil
    end

    local any_active = next(fullscreen_games) ~= nil
    if any_active and not auto_gamemode_active then
        auto_gamemode_active = true
        if not _G.hypr_manual_gamemode then
            _G.set_gamemode(true)
            hl.exec_cmd("~/.config/hypr/scripts/notify-ctl.sh dnd-on")
        end
    elseif not any_active and auto_gamemode_active then
        auto_gamemode_active = false
        if not _G.hypr_manual_gamemode then
            hl.exec_cmd("~/.config/hypr/scripts/notify-ctl.sh dnd-off")
            _G.set_gamemode(false)
        end
    end
end

local function sync_steam_window_mode(w)
    if not w or not w.mapped or not w.accepts_input or is_desktop_companion(w) then
        return
    end
    refresh_auto_gamemode(w)

    local addr = w.address
    if not addr or handled_game_windows[addr] then
        return
    end

    local cls = w.class or ""
    local icls = w.initial_class or ""
    local is_steam_app = string.match(cls, "^steam_app_") or string.match(icls, "^steam_app_")
    if not is_steam_app then
        return
    end

    if is_launcher_or_splash_title(w.title) then
        if not handled_launcher_windows[addr] then
            handled_launcher_windows[addr] = true
            if w.fullscreen and w.fullscreen ~= 0 then
                hl.dispatch(hl.dsp.window.fullscreen({ action = "unset", window = w }))
            end
            if not w.floating then
                hl.dispatch(hl.dsp.window.float({ window = w }))
            end
        end
    else
        -- First time this window resolves to an actual game title: promote to fullscreen once only
        handled_game_windows[addr] = true
        if w.floating and not w.pinned then
            hl.dispatch(hl.dsp.window.float({ window = w }))
        end
        if w.fullscreen == 0 then
            hl.dispatch(hl.dsp.window.fullscreen({ action = "set", window = w }))
        end
    end
end

local function cleanup_steam_window_tracking(w)
    if w and w.address then
        handled_game_windows[w.address] = nil
        handled_launcher_windows[w.address] = nil
        fullscreen_games[w.address] = nil
        if auto_gamemode_active and next(fullscreen_games) == nil then
            auto_gamemode_active = false
            if not _G.hypr_manual_gamemode then
                hl.exec_cmd("~/.config/hypr/scripts/notify-ctl.sh dnd-off")
                _G.set_gamemode(false)
            end
        end
    end
end

hl.on("window.open", sync_steam_window_mode)
hl.on("window.title", sync_steam_window_mode)
hl.on("window.fullscreen", refresh_auto_gamemode)
hl.on("window.close", cleanup_steam_window_tracking)
hl.on("window.destroy", cleanup_steam_window_tracking)

hl.window_rule({
    name  = "workspace_3_steam_main",
    match = {
        class = "^(steam)$",
        title = "^(Steam)$",
    },
    workspace = "3 silent",
})

hl.window_rule({
    name  = "monitor_dp1_steam",
    match = {
        class = "^(steam)$",
    },
    monitor = "DP-1",
})

hl.window_rule({
    name  = "no_focus_steam_toasts",
    match = {
        class = "^(steam)$",
        title = "^(notificationtoasts_.*_desktop)$",
    },
    no_focus = true,
    monitor = "DP-1 silent",
})

-- Workspace 2 apps
hl.window_rule({
    name  = "workspace_2_discord",
    match = {
        class = "^(discord)$",
    },
    workspace = 2,
})

hl.window_rule({
    name  = "workspace_2_spotifast",
    match = {
        class = "^(spotifast)$",
    },
    workspace = 2,
})

-- Drift screensaver dual-monitor rules
hl.window_rule({
    name = "drift_screensaver_dp1",
    match = { class = "^(drift-screensaver-dp1)$" },
    monitor = "DP-1",
    no_anim = true,
    border_size = 0,
    rounding = 0,
})

hl.window_rule({
    name = "drift_screensaver_dp2",
    match = { class = "^(drift-screensaver-dp2)$" },
    monitor = "DP-2",
    no_anim = true,
    border_size = 0,
    rounding = 0,
})

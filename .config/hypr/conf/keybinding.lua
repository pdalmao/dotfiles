---@module 'hl'

-- -----------------------------------------------------
-- Key Bindings
-- -----------------------------------------------------

local features = require("conf.features")
local mainMod = "SUPER"

-- Applications
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd("kitty"))
hl.bind(mainMod .. " + code:49", hl.dsp.exec_cmd("kitten quick-access-terminal"))
hl.bind(mainMod .. " + u", hl.dsp.exec_cmd("kitten quick-access-terminal"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("zen-browser || zen"))

-- Global Zen Browser "Little Zen" spotlight searchbar (Alt+L across all windows)
hl.bind("ALT + L", function()
    local active = hl.get_active_window()
    if active and active.class and active.class:match("^zen") then
        if active.title == "Little Zen" then
            hl.dispatch(hl.dsp.window.close({ window = "address:" .. active.address }))
            return
        end
        hl.dispatch(hl.dsp.send_shortcut({ mods = "ALT", key = "l", window = "address:" .. active.address }))
        return
    end

    local target = nil
    local fallback = nil
    for _, w in ipairs(hl.get_windows()) do
        if w.class and w.class:match("^zen") then
            fallback = fallback or w
            local t = w.title or ""
            if not t:match("Little Zen$") then
                target = w
                break
            end
        end
    end
    target = target or fallback

    if target then
        hl.dispatch(hl.dsp.send_shortcut({ mods = "ALT", key = "l", window = "address:" .. target.address }))
    else
        _G.pending_little_zen_launch = true
        hl.exec_cmd("zen-browser || zen", { workspace = "1 silent" })
    end
end)
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("nautilus --new-window"))
hl.bind(mainMod .. " + CTRL + C", hl.dsp.exec_cmd("gnome-calculator"))

-- Windows
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.exec_cmd("hyprctl activewindow -j | jq -r '.pid // empty' | xargs -r kill"))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + M", hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind(mainMod .. " + T", hl.dsp.window.float())
hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd("~/.config/hypr/scripts/toggleallfloat.sh"))
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + K", hl.dsp.layout("swapsplit"))
hl.bind(mainMod .. " + G", hl.dsp.group.toggle())

-- Focus
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

-- Mouse drag / resize
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Keyboard resize
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.resize({ x = 100, y = 0, relative = true }))
hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.resize({ x = -100, y = 0, relative = true }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.resize({ x = 0, y = 100, relative = true }))
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.resize({ x = 0, y = -100, relative = true }))

-- Swap windows
hl.bind(mainMod .. " + ALT + left", hl.dsp.window.swap({ direction = "left" }))
hl.bind(mainMod .. " + ALT + right", hl.dsp.window.swap({ direction = "right" }))
hl.bind(mainMod .. " + ALT + up", hl.dsp.window.swap({ direction = "up" }))
hl.bind(mainMod .. " + ALT + down", hl.dsp.window.swap({ direction = "down" }))

-- Cycle windows
hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end, { repeating = true })

-- Actions & Utilities
hl.bind(mainMod .. " + CTRL + R", hl.dsp.reload_config())
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.reload_config())

hl.bind(mainMod .. " + SHIFT + A", function()
    local enabled = hl.get_config("animations.enabled")
    hl.config({ animations = { enabled = not enabled } })
end)

hl.bind(mainMod .. " + PRINT", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh"))
hl.bind("CTRL + PRINT", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh --upload-area"))
hl.bind("PRINT", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh --upload-full"))
hl.bind("CTRL + SHIFT + PRINT", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh --upload-gif"))

hl.bind(mainMod .. " + CTRL + Q", hl.dsp.exec_cmd("~/.config/hypr/scripts/wlogout.sh"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("~/.config/hypr/scripts/waypaper.sh --random"))
hl.bind(mainMod .. " + CTRL + W", hl.dsp.exec_cmd("~/.config/hypr/scripts/waypaper.sh"))
hl.bind(mainMod .. " + ALT + W", hl.dsp.exec_cmd("~/.config/hypr/scripts/wallpaper-automation.sh"))
-- App Launcher (centred, dimmed)
hl.bind(mainMod .. " + CTRL + RETURN", function()
    if features.launcher == "vicinae" then
        local was_other = (_G.vicinae_mode ~= "launcher")
        if _G.set_vicinae_mode then
            _G.set_vicinae_mode("launcher")
        end
        if was_other then
            hl.exec_cmd("command -v vicinae >/dev/null 2>&1 && (vicinae state open && (vicinae close; sleep 0.08; vicinae open) || vicinae open) || (pkill rofi || rofi -show drun -replace -i)")
        else
            hl.exec_cmd("command -v vicinae >/dev/null 2>&1 && vicinae toggle || (pkill rofi || rofi -show drun -replace -i)")
        end
    else
        hl.exec_cmd("pkill rofi || rofi -show drun -replace -i")
    end
end)
hl.bind(mainMod .. " + CTRL + K", hl.dsp.exec_cmd("~/.config/hypr/scripts/keybindings.sh"))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("~/.config/hypr/scripts/notify-ctl.sh panel"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("~/.config/hypr/scripts/notify-ctl.sh dnd-toggle"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd("~/.config/hypr/scripts/shell-ctl.sh start"))
hl.bind(mainMod .. " + CTRL + B", hl.dsp.exec_cmd("~/.config/waybar/toggle.sh"))
-- Clipboard History (side panel, no dim)
hl.bind(mainMod .. " + V", function()
    if features.launcher == "vicinae" then
        local was_clip = (_G.vicinae_mode == "clipboard")
        if _G.set_vicinae_mode then
            _G.set_vicinae_mode("clipboard")
        end
        if was_clip then
            hl.exec_cmd("command -v vicinae >/dev/null 2>&1 && (vicinae state open && vicinae close || vicinae cmd launch clipboard:history) || ~/.config/hypr/scripts/cliphist.sh")
        else
            hl.exec_cmd("command -v vicinae >/dev/null 2>&1 && (vicinae state open && (vicinae close; sleep 0.08; vicinae cmd launch clipboard:history) || vicinae cmd launch clipboard:history) || ~/.config/hypr/scripts/cliphist.sh")
        end
    else
        hl.exec_cmd("~/.config/hypr/scripts/cliphist.sh")
    end
end)
-- Emoji Picker (side panel, no dim; falls back to Rofi emoji grid)
hl.bind(mainMod .. " + period", function()
    if features.launcher == "vicinae" then
        local was_emoji = (_G.vicinae_mode == "emoji")
        if _G.set_vicinae_mode then
            _G.set_vicinae_mode("emoji")
        end
        if was_emoji then
            hl.exec_cmd("command -v vicinae >/dev/null 2>&1 && (vicinae state open && vicinae close || vicinae cmd launch core:search-emojis) || ~/.config/hypr/scripts/emoji.sh")
        else
            hl.exec_cmd("command -v vicinae >/dev/null 2>&1 && (vicinae state open && (vicinae close; sleep 0.08; vicinae cmd launch core:search-emojis) || vicinae cmd launch core:search-emojis) || ~/.config/hypr/scripts/emoji.sh")
        end
    else
        hl.exec_cmd("~/.config/hypr/scripts/emoji.sh")
    end
end)
hl.bind(mainMod .. " + CTRL + T", hl.dsp.exec_cmd("~/.config/waybar/themeswitcher.sh"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("~/.config/hypr/scripts/power.sh lock"))
hl.bind(mainMod .. " + CTRL + L", hl.dsp.exec_cmd("~/.config/hypr/scripts/power.sh lock"))
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.exec_cmd("~/.config/hypr/scripts/hyprshade.sh"))
hl.bind(mainMod .. " + SHIFT + Escape", hl.dsp.exec_cmd("hyprctl kill"))
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("missioncenter"))

-- Toggle Game Mode (disables compositor eye-candy & enables DND)
hl.bind(mainMod .. " + ALT + G", function()
    local anim = hl.get_config("animations.enabled")
    if anim then
        _G.hypr_manual_gamemode = true
        _G.set_gamemode(true)
        hl.exec_cmd("~/.config/hypr/scripts/notify-ctl.sh dnd-on; notify-send -u critical -t 1500 'Gamemode activated' 'Animations, blur, glow, wobble, and notifications disabled'")
    else
        _G.hypr_manual_gamemode = false
        hl.exec_cmd("~/.config/hypr/scripts/notify-ctl.sh dnd-off")
        _G.set_gamemode(false)
        hl.exec_cmd("notify-send -t 1500 'Gamemode deactivated' 'Visual effects and notifications restored'")
    end
end)

-- Workspaces (1-10)
for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
    hl.bind(mainMod .. " + CTRL + " .. i, hl.dsp.exec_cmd("~/.config/hypr/scripts/moveTo.sh " .. i))
end
hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = 10 }))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }))
hl.bind(mainMod .. " + CTRL + 0", hl.dsp.exec_cmd("~/.config/hypr/scripts/moveTo.sh 10"))

hl.bind(mainMod .. " + Tab", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + CTRL + down", hl.dsp.focus({ workspace = "empty" }))

-- Media & Function Keys
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -q s +10%"))
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -q s 10%-"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 2%+; pgrep -x quickshell >/dev/null && quickshell ipc call shell triggerVolumeOsd"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-; pgrep -x quickshell >/dev/null && quickshell ipc call shell triggerVolumeOsd"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("pactl set-sink-mute @DEFAULT_SINK@ toggle; pgrep -x quickshell >/dev/null && quickshell ipc call shell triggerVolumeOsd"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("pactl set-source-mute @DEFAULT_SOURCE@ toggle"), { locked = true })
hl.bind("XF86Calculator", hl.dsp.exec_cmd("gnome-calculator"))
hl.bind("code:238", hl.dsp.exec_cmd("brightnessctl -d smc::kbd_backlight s +10"))
hl.bind("code:237", hl.dsp.exec_cmd("brightnessctl -d smc::kbd_backlight s 10-"))
hl.bind("Scroll_Lock", hl.dsp.exec_cmd("~/.config/hypr/scripts/replay-ctl.sh save"))


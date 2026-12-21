---@module 'hl'

-- -----------------------------------------------------
-- Monitors
-- -----------------------------------------------------

-- Primary ultrawide monitor (horizontal)
hl.monitor({
    output   = "DP-1",
    mode     = "3440x1440@165.0",
    position = "-3440x900",
    scale    = 1,
})

-- Secondary monitor (vertical, rotated 90 degrees counter-clockwise)
hl.monitor({
    output    = "DP-2",
    mode      = "2560x1440@59.95",
    position  = "0x0",
    scale     = 1,
    transform = 1,
})

-- Re-assert DPMS off when a monitor bounces via DisplayPort Deep Sleep HPD while idle or locked
local function flag_exists(name)
    local path = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/" .. name
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    return false
end

hl.on("monitor.added", function(mon)
    local mon_name = mon and mon.name or nil
    if not mon_name then
        return
    end
    if flag_exists("hypridle-screen-off") then
        hl.timer(function()
            if flag_exists("hypridle-screen-off") then
                hl.dispatch(hl.dsp.dpms({ action = "off", monitor = mon_name }))
            end
        end, { timeout = 200, type = "oneshot" })
    elseif flag_exists("hyprlock-active") and mon_name == "DP-2" then
        hl.timer(function()
            if flag_exists("hyprlock-active") then
                hl.dispatch(hl.dsp.dpms({ action = "off", monitor = "DP-2" }))
            end
        end, { timeout = 200, type = "oneshot" })
    end
end)

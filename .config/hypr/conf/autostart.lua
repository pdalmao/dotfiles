---@module 'hl'

local features = require("conf.features")

-- -----------------------------------------------------
-- Autostart Services & Applications
-- -----------------------------------------------------

hl.on("hyprland.start", function()
    -- Sync Wayland environment with DBus & systemd before restarting XDG portal
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=Hyprland && systemctl --user restart xdg-desktop-portal")

    -- Core desktop services
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    hl.exec_cmd("~/.config/hypr/scripts/wallpaper-restore.sh")
    hl.exec_cmd("~/.config/waybar/launch.sh")
    hl.exec_cmd("~/.config/hypr/scripts/notify-ctl.sh start")
    hl.exec_cmd("~/.config/hypr/scripts/gtk.sh")
    hl.exec_cmd("hypridle")
    if features.launcher == "vicinae" then
        hl.exec_cmd("if command -v vicinae >/dev/null 2>&1; then vicinae server; else wl-paste --watch cliphist store; fi")
    else
        hl.exec_cmd("wl-paste --watch cliphist store")
    end

    -- User applications
    hl.exec_cmd("kitty")
    hl.exec_cmd("spotifast")
    hl.exec_cmd("discord")
    hl.exec_cmd("sleep 5 && SDL_DBUS_SCREEN_SAVER_INHIBIT=0 DBUS_FATAL_WARNINGS=0 steam --password-store=basic")
    hl.exec_cmd("sleep 8 && ~/.config/hypr/scripts/replay-ctl.sh start")
end)

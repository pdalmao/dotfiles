---@module 'hl'

-- -----------------------------------------------------
-- Autostart Services & Applications
-- -----------------------------------------------------

hl.on("hyprland.start", function()
    -- Sync Wayland environment with DBus & systemd and restart XDG portal
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=Hyprland")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=Hyprland")
    hl.exec_cmd("systemctl --user restart xdg-desktop-portal")

    -- Core desktop services
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    hl.exec_cmd("~/.config/hypr/scripts/wallpaper-restore.sh")
    hl.exec_cmd("mako")
    hl.exec_cmd("~/.config/hypr/scripts/gtk.sh")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("wl-paste --watch cliphist store")

    -- User applications
    hl.exec_cmd("kitty")
    hl.exec_cmd("spotifast")
    hl.exec_cmd("discord")
    hl.exec_cmd("sleep 5 && SDL_DBUS_SCREEN_SAVER_INHIBIT=0 DBUS_FATAL_WARNINGS=0 steam --password-store=basic")
    hl.exec_cmd("sleep 30 && rm -rf /home/pda/.config/obs-studio/.sentinel && obs --startreplaybuffer --minimize-to-tray")

    -- Plugins
    hl.exec_cmd("hyprctl plugin load ~/.config/hypr/plugins/hypr-autoscroll.so")
end)

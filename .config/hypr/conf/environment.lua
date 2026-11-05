---@module 'hl'

-- -----------------------------------------------------
-- Environment Variables
-- -----------------------------------------------------

-- XDG Desktop Portal
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- QT
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", 1)
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", 1)

-- GDK
hl.env("GDK_SCALE", 1)

-- Toolkit Backend
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("CLUTTER_BACKEND", "wayland")

-- Mozilla
hl.env("MOZ_ENABLE_WAYLAND", 1)

-- Cursor size
hl.env("XCURSOR_SIZE", 24)
hl.env("HYPRCURSOR_SIZE", 24)

-- Ozone
hl.env("OZONE_PLATFORM", "wayland")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")

-- Gaming: RDNA 4 / RADV Optimisations (Ray Tracing & Next-Gen Geometry Pipeline)
hl.env("RADV_PERFTEST", "rt,nggc")

-- Gaming: Increase Mesa shader cache size to prevent shader compilation stutter
hl.env("MESA_SHADER_CACHE_MAX_SIZE", "10G")


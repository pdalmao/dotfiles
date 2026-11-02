---@module 'hl'

-- -----------------------------------------------------
-- Cursor Theme & Settings
-- -----------------------------------------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor BreezeX-RosePineDawn-Linux 24")
end)

hl.config({
    cursor = {
        no_hardware_cursors  = false, -- Optimized (#2): hardware cursor plane enabled for AMD RX 9070 XT
        -- no_hardware_cursors = true, -- Revert (#2): uncomment this line (and comment above) to use software cursor
        no_warps             = true,
        zoom_rigid           = true,
        zoom_detached_camera = false,
        zoom_disable_aa      = true,
    },
})

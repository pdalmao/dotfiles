---@module 'hl'

local M = {

    background = "rgba(191114ff)",

    error = "rgba(ffb4abff)",

    error_container = "rgba(93000aff)",

    inverse_on_surface = "rgba(372e31ff)",

    inverse_primary = "rgba(884a69ff)",

    inverse_surface = "rgba(eedfe3ff)",

    on_background = "rgba(eedfe3ff)",

    on_error = "rgba(690005ff)",

    on_error_container = "rgba(ffdad6ff)",

    on_primary = "rgba(521d3aff)",

    on_primary_container = "rgba(ffd8e7ff)",

    on_primary_fixed = "rgba(380724ff)",

    on_primary_fixed_variant = "rgba(6d3351ff)",

    on_secondary = "rgba(412a34ff)",

    on_secondary_container = "rgba(fdd9e7ff)",

    on_secondary_fixed = "rgba(2a151fff)",

    on_secondary_fixed_variant = "rgba(59404bff)",

    on_surface = "rgba(eedfe3ff)",

    on_surface_variant = "rgba(d4c2c8ff)",

    on_tertiary = "rgba(4a2810ff)",

    on_tertiary_container = "rgba(ffdbc7ff)",

    on_tertiary_fixed = "rgba(301401ff)",

    on_tertiary_fixed_variant = "rgba(643e24ff)",

    outline = "rgba(9d8d92ff)",

    outline_variant = "rgba(504348ff)",

    primary = "rgba(fdb0d3ff)",

    primary_container = "rgba(6d3351ff)",

    primary_fixed = "rgba(ffd8e7ff)",

    primary_fixed_dim = "rgba(fdb0d3ff)",

    scrim = "rgba(000000ff)",

    secondary = "rgba(e0bdcbff)",

    secondary_container = "rgba(59404bff)",

    secondary_fixed = "rgba(fdd9e7ff)",

    secondary_fixed_dim = "rgba(e0bdcbff)",

    shadow = "rgba(000000ff)",

    source_color = "rgba(f156aeff)",

    surface = "rgba(191114ff)",

    surface_bright = "rgba(40373aff)",

    surface_container = "rgba(251d21ff)",

    surface_container_high = "rgba(30282bff)",

    surface_container_highest = "rgba(3b3236ff)",

    surface_container_low = "rgba(21191dff)",

    surface_container_lowest = "rgba(130c0fff)",

    surface_dim = "rgba(191114ff)",

    surface_tint = "rgba(fdb0d3ff)",

    surface_variant = "rgba(504348ff)",

    tertiary = "rgba(f2bb99ff)",

    tertiary_container = "rgba(643e24ff)",

    tertiary_fixed = "rgba(ffdbc7ff)",

    tertiary_fixed_dim = "rgba(f2bb99ff)",

}

for k, v in pairs(M) do
    _G[k] = v
end

_G.color8 = M.primary
_G.color11 = M.on_surface

return M

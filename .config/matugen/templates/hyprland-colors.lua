---@module 'hl'

local M = {
<* for name, value in colors *>
    {{name}} = "rgba({{value.default.hex_stripped}}ff)",
<* endfor *>
}

for k, v in pairs(M) do
    _G[k] = v
end

_G.color8 = M.primary
_G.color11 = M.on_surface

return M

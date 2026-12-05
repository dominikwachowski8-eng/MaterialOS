-- Shared helpers for MaterialOS's Hyprland configs (Hyprland reads Lua configs).
-- Every block is wrapped in pcall: one option a Hyprland update renames must never take the key binds with it.
local M = {}
function M.try(what, f)
    local ok, err = pcall(f)
    if not ok then print("[materialos] " .. what .. ": " .. tostring(err)) end
    return ok
end
-- GPU / virtual machine settings written at boot by materialos-drivers
function M.gpu() M.try("hypr-gpu", function() dofile("/run/materialos/hypr-gpu.lua") end) end
function M.curves()
    M.try("curves", function()
        hl.curve("emphasizedDecel", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
        hl.curve("emphasizedAccel", { type = "bezier", points = { { 0.3, 0 }, { 0.8, 0.15 } } })
        hl.curve("standard", { type = "bezier", points = { { 0.2, 0 }, { 0, 1 } } })
    end)
end
function M.anim(leaf, speed, curve, style)
    M.try("animation " .. leaf, function()
        hl.animation({ leaf = leaf, enabled = true, speed = speed, bezier = curve, style = style })
    end)
end
function M.autostart(cmds)
    hl.on("hyprland.start", function()
        for _, c in ipairs(cmds) do M.try("exec " .. c, function() hl.exec_cmd(c) end) end
    end)
end
function M.bind(keys, action, opts)
    M.try("bind " .. keys, function() hl.bind(keys, action(), opts) end)
end
return M

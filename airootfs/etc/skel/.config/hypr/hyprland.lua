-- MaterialOS desktop (Hyprland reads this Lua file; the old hyprland.conf format is gone)
local M = dofile("/etc/xdg/hypr/materialos.lua")
local home = os.getenv("HOME")
local ok, C = pcall(dofile, home .. "/.config/hypr/colors.lua")
if not ok or type(C) ~= "table" then C = { primary = "rgb(d0bcff)", outline_variant = "rgb(49454f)" } end

-- key binds first, so a bad option further down can never leave you without them
local exec = function(c) return function() return hl.dsp.exec_cmd(c) end end
local ipc = function(t) return exec("quickshell -c materialos ipc call " .. t .. " toggle") end
M.bind("SUPER + Return", exec("foot"))
M.bind("SUPER + E", exec("nautilus"))
M.bind("SUPER + B", exec("chromium"))
M.bind("SUPER + Q", function() return hl.dsp.window.close() end)
M.bind("SUPER + F", function() return hl.dsp.window.fullscreen({ action = "toggle" }) end)
M.bind("SUPER + V", function() return hl.dsp.window.float({ action = "toggle" }) end)
M.bind("SUPER + L", exec("materialos-lock"))
M.bind("SUPER + Space", ipc("launcher"))
M.bind("SUPER + A", ipc("assistant"))
M.bind("Super_L", ipc("launcher"), { release = true })
M.bind("SUPER + N", ipc("quicksettings"))
M.bind("SUPER + SHIFT + N", ipc("notifications"))
M.bind("SUPER + I", exec("materialos-settings"))
M.bind("SUPER + S", exec("gnome-software"))
M.bind("SUPER + SHIFT + D", exec([[materialos-theme "" $(test "$(cat ~/.local/state/materialos/mode)" = dark && echo light || echo dark)]]))
M.bind("Print", exec([[grim -g "$(slurp)" - | wl-copy]]))
M.bind("XF86AudioRaiseVolume", exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true })
M.bind("XF86AudioLowerVolume", exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { repeating = true })
M.bind("XF86AudioMute", exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
M.bind("XF86MonBrightnessUp", exec("brightnessctl s 5%+"), { repeating = true })
M.bind("XF86MonBrightnessDown", exec("brightnessctl s 5%-"), { repeating = true })
M.bind("SUPER + mouse:272", function() return hl.dsp.window.drag() end, { mouse = true })
M.bind("SUPER + mouse:273", function() return hl.dsp.window.resize() end, { mouse = true })
for i = 1, 5 do
    M.bind("SUPER + " .. i, function() return hl.dsp.focus({ workspace = i }) end)
    M.bind("SUPER + SHIFT + " .. i, function() return hl.dsp.window.move({ workspace = i }) end)
end
M.bind("SUPER + left", function() return hl.dsp.focus({ direction = "l" }) end)
M.bind("SUPER + right", function() return hl.dsp.focus({ direction = "r" }) end)

M.try("monitor", function() hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 }) end)
M.try("monitors.lua", function() dofile(home .. "/.config/hypr/monitors.lua") end)
M.gpu()

hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("XCURSOR_SIZE", "24")

M.autostart({
    "hyprpaper",
    "/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1",
    [[sed -i "s|/home/__USER__|$HOME|" ~/.config/qt6ct/qt6ct.conf ~/.config/qt5ct/qt5ct.conf; materialos-theme]],
    "quickshell -c materialos",
    "hypridle",
    "darkman run",
    -- first-run setup (only until it has been completed once)
    "sleep 1.2; materialos-welcome --first-run",
})

M.try("general", function() hl.config({ general = { gaps_in = 6, gaps_out = 12, border_size = 2, layout = "dwindle" } }) end)
M.try("borders", function() hl.config({ general = { col = { active_border = C.primary, inactive_border = C.outline_variant } } }) end)
M.try("decoration", function() hl.config({ decoration = { rounding = 16, shadow = { enabled = false } } }) end)
-- blur preference survives reloads (Settings > Appearance > Blur); off in software rendering
local blur_on = true
local f = io.open(home .. "/.local/state/materialos/blur")
if f then blur_on = f:read("l") ~= "off"; f:close() end
if os.getenv("MATERIALOS_SOFTWARE_RENDERING") == "1" then blur_on = false end
M.try("blur", function()
    hl.config({ decoration = { blur = { enabled = blur_on, size = 10, passes = 3, noise = 0.02, contrast = 1.0,
        brightness = 1.0, vibrancy = 0.25, popups = true, new_optimizations = true, xray = false } } })
end)

-- Material 3 motion tokens
M.curves()
M.anim("windowsIn", 4, "emphasizedDecel", "popin 90%")
M.anim("windowsOut", 3, "emphasizedAccel", "popin 90%")
M.anim("windowsMove", 4, "emphasizedDecel")
M.anim("border", 5, "standard")
M.anim("fade", 3, "standard")
M.anim("layersIn", 4, "emphasizedDecel", "slide")
M.anim("layersOut", 3, "emphasizedAccel", "slide")
M.anim("workspaces", 5, "emphasizedDecel", "slidefade 15%")
M.anim("specialWorkspace", 5, "emphasizedDecel", "slidefadevert 20%")
M.anim("fadeDim", 4, "standard")
M.anim("fadeLayersIn", 3, "standard")
M.anim("fadeLayersOut", 2, "emphasizedAccel")
M.anim("zoomFactor", 5, "emphasizedDecel")

M.try("input", function() hl.config({ input = { kb_layout = "us", touchpad = { natural_scroll = true } } }) end)
M.try("gestures", function() hl.config({ gestures = { workspace_swipe = true } }) end)
M.try("misc", function() hl.config({ misc = { disable_hyprland_logo = true, force_default_wallpaper = 0 } }) end)

M.try("window rules", function()
    hl.window_rule({ match = { class = "^(org\\.materialos\\.(Welcome|Installer))$" }, float = true, center = true })
    hl.window_rule({ match = { class = "^(org\\.materialos\\.Welcome)$" }, size = { 820, 640 } })
end)
-- frosted glass behind every shell surface (bar, dock, panels, popups); fully transparent pixels stay sharp
M.try("layer rules", function()
    hl.layer_rule({ match = { namespace = "materialos-.*" }, blur = true, ignore_alpha = 0.05, blur_popups = true })
end)
for _, ns in ipairs({ "quicksettings", "launcher", "notifications", "assistant" }) do
    M.try("no_anim " .. ns, function() hl.layer_rule({ match = { namespace = "materialos-" .. ns }, no_anim = true }) end)
end

-- live ISO only: materialos-setup-live adds the installer here
M.try("live.lua", function() local p = home .. "/.config/hypr/live.lua"; if io.open(p) then dofile(p) end end)

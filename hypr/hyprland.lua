-- voyager — Hyprland config (Hyprland 0.57+, Lua). Written by ./hypr/install.sh;
-- edit it in the voyager repo, or override it in ~/.config/hypr/user.lua, which
-- this file loads last. Docs: hypr/hypr.md
--
-- To change one of the keys below in user.lua, unbind its exact string first
-- (binding a key twice runs both binds):
--   hl.unbind("SUPER + Q")
--   hl.bind("SUPER + Q", hl.dsp.exec_cmd("foot"))

local home = os.getenv("HOME")
local config = os.getenv("XDG_CONFIG_HOME") or home .. "/.config"
local bin = home .. "/.local/bin" -- full paths: ~/.local/bin is often not on Hyprland's PATH
local eww_scripts = config .. "/eww/scripts"
local terminal = "kitty"
local launcher = "rofi -show drun"

------------------
---- MONITORS ----
------------------
-- every monitor at its preferred mode, placed automatically; set yours in user.lua
hl.monitor({ output = "", mode = "preferred", position = "auto" })

----------------
---- CURSOR ----
----------------
-- Set before Hyprland loads its cursor, and (third argument true) exported to the
-- systemd/D-Bus environment, so apps started as services get it too. The size is
-- 24 unless XCURSOR_SIZE (and HYPRCURSOR_SIZE) is already set, e.g. in uwsm/env.
-- A theme change takes effect at the next login (or: hyprctl setcursor <theme> <size>).
local xcursor_theme = "BreezeX-RosePine-Linux" -- AUR rose-pine-cursor: apps
local hyprcursor_theme = "rose-pine-hyprcursor" -- AUR rose-pine-hyprcursor: Hyprland itself
local cursor_size = os.getenv("XCURSOR_SIZE") or "24"
hl.env("XCURSOR_THEME", xcursor_theme, true)
hl.env("XCURSOR_SIZE", cursor_size, true)
hl.env("HYPRCURSOR_THEME", hyprcursor_theme, true)
hl.env("HYPRCURSOR_SIZE", os.getenv("HYPRCURSOR_SIZE") or cursor_size, true)

-------------------
---- AUTOSTART ----
-------------------
-- The bar, the wallpaper and hypridle start as systemd user services, not here.
hl.on("hyprland.start", function()
    hl.exec_cmd('gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"') -- GTK4
    hl.exec_cmd('gsettings set org.gnome.desktop.interface gtk-theme "adw-gtk3"')
    -- GTK's cursor: read at start, after user.lua, so an hl.env there applies here too
    hl.exec_cmd('gsettings set org.gnome.desktop.interface cursor-theme "' .. os.getenv("XCURSOR_THEME") .. '"')
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size " .. os.getenv("XCURSOR_SIZE"))
end)

-----------------------
---- LOOK AND FEEL ----
-----------------------
hl.config({
    general = {
        border_size = 1,
        gaps_in = 1,
        gaps_out = 1,
        resize_on_border = false,
        allow_tearing = false,
        layout = "dwindle",
    },

    decoration = {
        rounding = 3,
        rounding_power = 3,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        shadow = {
            enabled = true,
            range = 4,
            render_power = 3,
            color = "rgba(26, 26, 26, 0.93)",
        },
        blur = {
            enabled = true,
            size = 3,
            passes = 1,
            vibrancy = 0.1696,
        },
    },

    animations = { enabled = true },

    dwindle = { preserve_split = true },
    master = { new_status = "master" },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
    },

    input = {
        kb_layout = "us",
        follow_mouse = 1,
        sensitivity = 0,
    },
})

-- Border colours follow voyager's light/dark mode (lib/palette): voyager-theme's
-- hook for Hyprland (theme.d/hypr) calls this through `hyprctl eval`.
local borders = {
    light = {
        active = { colors = { "rgba(139, 143, 240, 0.93)", "rgba(20, 20, 31, 0.93)" }, angle = 225 }, -- indigo, navy
        inactive = "rgba(90, 90, 120, 0.67)", -- dim-light
    },
    dark = {
        active = { colors = { "rgba(94, 234, 212, 0.93)", "rgba(139, 143, 240, 0.93)" }, angle = 225 }, -- teal, indigo
        inactive = "rgba(122, 122, 160, 0.67)", -- dim-dark
    },
}
function voyager_borders(mode)
    local b = borders[mode] or borders.dark
    hl.config({ general = { col = { active_border = b.active, inactive_border = b.inactive } } })
end

-- the saved mode; dark without voyager-theme
local function current_mode()
    local p = io.popen(bin .. "/voyager-theme 2>/dev/null")
    if not p then return "dark" end
    local mode = p:read("l")
    p:close()
    return (mode == "light" or mode == "dark") and mode or "dark"
end
voyager_borders(current_mode())

hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

local function anim(leaf, speed, curve, style)
    hl.animation({ leaf = leaf, enabled = true, speed = speed, bezier = curve, style = style })
end
anim("global", 10, "default")
anim("border", 5.39, "easeOutQuint")
anim("windows", 4.79, "easeOutQuint")
anim("windowsIn", 4.1, "easeOutQuint", "popin 87%")
anim("windowsOut", 1.49, "linear", "popin 87%")
anim("fadeIn", 1.73, "almostLinear")
anim("fadeOut", 1.46, "almostLinear")
anim("fade", 3.03, "quick")
anim("layers", 3.81, "easeOutQuint")
anim("layersIn", 4, "easeOutQuint", "fade")
anim("layersOut", 1.5, "linear", "fade")
anim("fadeLayersIn", 1.79, "almostLinear")
anim("fadeLayersOut", 1.39, "almostLinear")
anim("workspaces", 1.94, "almostLinear", "fade")
anim("workspacesIn", 1.21, "almostLinear", "fade")
anim("workspacesOut", 1.94, "almostLinear", "fade")

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

---------------------
---- KEYBINDINGS ----
---------------------
-- Every key below is listed, in this exact form, in the README (hl.unbind needs it).

-- apps
hl.bind("SUPER + Q", hl.dsp.exec_cmd(terminal))
hl.bind("SUPER + R", hl.dsp.exec_cmd(launcher))
hl.bind("SUPER + S", hl.dsp.exec_cmd("hyprshot -m region"))

-- voyager: lock screen, bar, power menu, light/dark
hl.bind("SUPER + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind("SUPER + G", hl.dsp.exec_cmd(eww_scripts .. "/bars.sh toggle"))
hl.bind("SUPER + H", hl.dsp.exec_cmd(eww_scripts .. "/popup.sh power_menu"))
hl.bind("SUPER + T", hl.dsp.exec_cmd(bin .. "/voyager-theme toggle"))

-- windows
hl.bind("SUPER + C", hl.dsp.window.close())
hl.bind("SUPER + M", hl.dsp.exit())
hl.bind("SUPER + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind("SUPER + left", hl.dsp.focus({ direction = "left" }))
hl.bind("SUPER + right", hl.dsp.focus({ direction = "right" }))
hl.bind("SUPER + up", hl.dsp.focus({ direction = "up" }))
hl.bind("SUPER + down", hl.dsp.focus({ direction = "down" }))
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- workspaces: SUPER + 1..9, 0 (10) to switch, SUPER + SHIFT + 1..9 to move the window there
for i = 1, 10 do
    local k = i % 10
    hl.bind("SUPER + " .. k, hl.dsp.focus({ workspace = i }))
    if i < 10 then
        hl.bind("SUPER + SHIFT + " .. k, hl.dsp.window.move({ workspace = i }))
    end
end
-- cycle through existing workspaces
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind("SUPER + tab", hl.dsp.focus({ workspace = "e+1" }))
hl.bind("SUPER + SHIFT + tab", hl.dsp.focus({ workspace = "e-1" }))

-- volume, mic and brightness keys (also on the lock screen, and held down)
local le = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), le)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), le)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), le)
-- mic keys act only when a mic exists: without one, wpctl's @DEFAULT_AUDIO_SOURCE@ is the speaker
local if_mic = "pactl get-source-volume @DEFAULT_SOURCE@ >/dev/null 2>&1 && "
hl.bind("SHIFT + XF86AudioRaiseVolume", hl.dsp.exec_cmd(if_mic .. "wpctl set-volume -l 1 @DEFAULT_AUDIO_SOURCE@ 5%+"), le)
hl.bind("SHIFT + XF86AudioLowerVolume", hl.dsp.exec_cmd(if_mic .. "wpctl set-volume @DEFAULT_AUDIO_SOURCE@ 5%-"), le)
hl.bind("SHIFT + XF86AudioMute", hl.dsp.exec_cmd(if_mic .. "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), le)
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e2 -n2 set 5%+"), le)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e2 -n2 set 5%-"), le)

-- media keys (also on the lock screen)
local l = { locked = true }
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), l)
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), l)
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), l)
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), l)
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"), l)

------------------------------
---- WINDOWS & WORKSPACES ----
------------------------------
-- ignore maximize requests from apps
hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- fix some dragging issues with XWayland
hl.window_rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-------------------
---- YOUR OWN ----
-------------------
-- Last, so it can change anything above. A mistake in it shows as a config error.
local user = config .. "/hypr/user.lua"
local f = io.open(user, "r")
if f then
    f:close()
    dofile(user)
end

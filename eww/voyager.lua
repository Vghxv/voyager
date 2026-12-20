-- voyager — keybinds for voyager's bar and light/dark switch. Written by ./eww/install.sh;
-- edit them in the voyager repo. hyprland.lua loads this file if it exists:
--   pcall(dofile, (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/voyager.lua")
-- Full paths: ~/.local/bin is often not on Hyprland's PATH.

local home = os.getenv("HOME")
local config = os.getenv("XDG_CONFIG_HOME") or home .. "/.config"
local eww_scripts = config .. "/eww/scripts"

hl.bind("SUPER + G", hl.dsp.exec_cmd(eww_scripts .. "/bars.sh toggle"))        -- hide / show the bars
hl.bind("SUPER + H", hl.dsp.exec_cmd(eww_scripts .. "/popup.sh power_menu"))   -- power menu
hl.bind("SUPER + T", hl.dsp.exec_cmd(home .. "/.local/bin/voyager-theme toggle")) -- light / dark

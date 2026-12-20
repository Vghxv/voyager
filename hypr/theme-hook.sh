#!/usr/bin/env bash
# voyager-theme hook for Hyprland: recolour the window borders.
#
#   theme-hook.sh light|dark
#
# Installed to $XDG_DATA_HOME/voyager/theme.d/hypr. Calls voyager_borders(), which
# voyager's hyprland.lua defines, in the running Hyprland. Not running: nothing to
# do, hyprland.lua picks the saved mode when it loads.

set -uo pipefail

case "${1:-}" in light|dark) ;; *) echo "usage: theme-hook.sh light|dark" >&2; exit 2 ;; esac

command -v hyprctl >/dev/null && hyprctl monitors >/dev/null 2>&1 || exit 0
out=$(hyprctl eval "voyager_borders('$1')" 2>&1)
[[ "$out" == ok ]] || { echo "hyprctl eval failed: $out (is ~/.config/hypr/hyprland.lua voyager's? ./hypr/install.sh)"; exit 1; }

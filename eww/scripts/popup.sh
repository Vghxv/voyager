#!/usr/bin/env bash
# Toggle a bar popup (sound or power_menu, see popup.yuck) and the closer window
# under it. Any other open popup is closed first: one popup at a time.
#
#   popup.sh <popup> [monitor]   monitor defaults to the focused one (for a keybind)
#
# Needs: eww on PATH, hyprctl and jq (no monitor given).
# Docs:  eww/eww.md

source "$(dirname "$0")/lib.sh"

popup="${1:?usage: $0 <popup> [monitor]}"
monitor="${2:-$(hyprctl activeworkspace -j | jq -r .monitor)}"

# popups are open as <popup> + <popup>_closer
for closer in $(timeout 3 eww active-windows | sed -n 's/^\([^:]*_closer\):.*/\1/p'); do
  [[ "$closer" == "${popup}_closer" ]] || eww close "${closer%_closer}" "$closer"
done

# --no-daemonize: a busy eww that answers late must not make this start a second daemon
eww open-many --no-daemonize --toggle "popup_closer:${popup}_closer" "$popup" \
  --arg "${popup}_closer:monitor=$monitor" \
  --arg "${popup}_closer:popup=$popup" \
  --arg "$popup:monitor=$monitor"

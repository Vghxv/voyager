#!/usr/bin/env bash
# Install the eww bar: copy this folder to $XDG_CONFIG_HOME/eww and reload eww in place.
#
#   ./eww/install.sh
#
# One way: the repo is the source of truth, nothing is backed up or read back.
# Docs: eww/eww.md

set -euo pipefail

SRC="$(dirname "$(readlink -f "$0")")"
# shellcheck source=../lib/common.sh
source "$SRC/../lib/common.sh"

DEST="$CONFIG_HOME/eww"

parse_option -- "$@"
require_user
command -v eww >/dev/null || { red "eww is not on PATH. Install it (AUR: eww) and put it on PATH."; exit 1; }
check_deps "$SRC/deps"

require_lfs_files "$SRC"/icons/*/*.png
install -d "$DEST/scripts" "$DEST/assets/light" "$DEST/assets/dark"
install -m 644 "$SRC"/*.yuck "$SRC"/eww.scss "$DEST"/
install -m 755 "$SRC"/scripts/*.sh "$DEST/scripts"/
install -m 644 "$SRC"/icons/light/*.png "$DEST/assets/light"/
install -m 644 "$SRC"/icons/dark/*.png "$DEST/assets/dark"/
install_theme_hook eww "$SRC/theme-hook.sh"
echo "Installed the bar to $DEST ($(read_mode) mode)"

if eww ping >/dev/null 2>&1; then
  # Reload in place, never restart: the eww process (and the systray it holds) stays,
  # so tray icons are left alone, and eww reopens the bars itself. `eww reload` prints
  # config errors. eww waits only 100 ms for the daemon's answer: "Error reading
  # response from server" means it answered late, not that it failed.
  if ! out=$(eww reload 2>&1) && [[ "$out" != *"Error reading response from server"* ]]; then
    printf '%s\n' "$out"
    red "The bar did not reload: fix the error above, then run this again."
    exit 1
  fi
  green "Reloaded the bar"
else
  echo "eww is not running. Start it:  $DEST/scripts/bars.sh   (at login: see eww/eww.md#start)"
fi

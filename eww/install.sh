#!/usr/bin/env bash
# Install the eww bar: copy this folder to ~/.config/eww and reload eww in place.
#
#   ./eww/install.sh
#
# One way: the repo is the source of truth, nothing is backed up or read back.
# Set EWW=/path/to/eww to use an eww that is not on PATH.
# Docs: eww/eww.md

set -euo pipefail

SRC="$(dirname "$(readlink -f "$0")")"
# shellcheck source=../lib/common.sh
source "$SRC/../lib/common.sh"

DEST="$HOME/.config/eww"
EWW="${EWW:-eww}"

parse_option -- "$@"
require_user
command -v "$EWW" >/dev/null || { red "eww is not on PATH. Install it (AUR: eww) or set EWW=/path/to/eww."; exit 1; }
check_deps "$SRC/deps"

require_lfs_files "$SRC"/icons/*/*.png
install -d "$DEST/scripts" "$DEST/assets/light" "$DEST/assets/dark"
install -m 644 "$SRC"/*.yuck "$SRC"/eww.scss "$DEST"/
install -m 755 "$SRC"/scripts/*.sh "$DEST/scripts"/
install -m 644 "$SRC"/icons/light/*.png "$DEST/assets/light"/
install -m 644 "$SRC"/icons/dark/*.png "$DEST/assets/dark"/
install_theme_hook eww "$SRC/theme-hook.sh"
echo "Installed the bar to $DEST ($(read_mode) mode)"

if "$EWW" ping >/dev/null 2>&1; then
  # Reload in place, never restart: the eww process (and the systray it holds) stays,
  # so tray icons are left alone. `eww reload` waits for the reload and prints config
  # errors. bars.sh then reopens any bar the reload left closed (stock eww 0.6 cannot
  # reopen windows opened with --arg). eww waits only 100 ms for the daemon's answer:
  # "Error reading response from server" means it answered late, not that it failed.
  log="${XDG_STATE_HOME:-$HOME/.local/state}/voyager/eww.log"
  if ! out=$("$EWW" reload 2>&1) && [[ "$out" != *"Error reading response from server"* ]]; then
    printf '%s\n' "$out"
    red "The bar did not reload: fix the error above, then run this again. Log: $log"
    exit 1
  fi
  if EWW="$EWW" "$DEST/scripts/bars.sh"; then
    green "Reloaded the bar"
  else
    red "The bar reloaded, but not every bar opened. See why:  $log"
    exit 1
  fi
else
  echo "eww is not running. Start it:  $DEST/scripts/bars.sh   (at login: see eww/eww.md#start)"
fi

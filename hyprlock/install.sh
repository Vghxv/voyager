#!/usr/bin/env bash
# Install the lock screen: the probe to voyager's data folder, config to hyprlock.conf.
# The background is the wallpaper's lock.png if there is one, else plain navy.
#
#   ./hyprlock/install.sh            install (backs up your current hyprlock.conf)
#   ./hyprlock/install.sh --restore  put that backup back
#
# Docs: hyprlock/hyprlock.md

set -euo pipefail

SRC="$(dirname "$(readlink -f "$0")")"
# shellcheck source=../lib/common.sh
source "$SRC/../lib/common.sh"

CONF="$HOME/.config/hypr/hyprlock.conf"

parse_option --restore -- "$@"
require_user
if [[ "$OPT" == --restore ]]; then restore_latest "$CONF"; exit; fi

check_deps "$SRC/deps"

require_lfs_files "$SRC"/probe.png
install -D -m 644 "$SRC"/probe.png "$VOYAGER_DATA"/probe.png
echo "Copied the probe to $VOYAGER_DATA"
[[ -s "$VOYAGER_STATE/lock.png" ]] || yellow "  ! No $VOYAGER_STATE/lock.png: the background is plain navy"

backup_file "$CONF" "$SRC/hyprlock.conf"
install -D -m 644 "$SRC"/hyprlock.conf "$CONF"
echo "Installed $CONF"

echo
echo "Try it:  hyprlock   (unlock with your user password)"
echo "Undo:    ./hyprlock/install.sh --restore"

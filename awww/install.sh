#!/usr/bin/env bash
# Install the wallpaper: build voyager-sky, run awww as a systemd user service and
# show the sky (your last chosen view, or Voyager 1 in the middle the first time).
# Drag mode's `voyager-sky listen` runs as a second user service, started with the
# graphical session and restarted here whenever the binary changes.
#
#   ./awww/install.sh            install / update (keeps the view you chose in drag mode)
#   ./awww/install.sh --restore  stop awww and put your previous unit back (or remove voyager's),
#                                and stop and remove the voyager-sky listener
#
# Docs: awww/awww.md

set -euo pipefail

SRC="$(dirname "$(readlink -f "$0")")"
# shellcheck source=../lib/common.sh
source "$SRC/../lib/common.sh"

UNIT=awww.service
UNIT_FILE="$SYSTEMD_USER/$UNIT"
LISTEN_UNIT=voyager-sky.service
LISTEN_FILE="$SYSTEMD_USER/$LISTEN_UNIT"
SKY_CMD="$BIN_DIR/voyager-sky"
OWN_UNIT_FILE="$SYSTEMD_OWN/$UNIT"     # would override voyager's, so it is moved aside
HYPR_CONF="$HOME/.config/hypr/hyprland.lua"

restore() {
  if systemctl --user disable --now "$LISTEN_UNIT" 2>/dev/null; then green "Stopped and disabled $LISTEN_UNIT"; fi
  if [[ -f "$LISTEN_FILE" ]]; then rm -f "$LISTEN_FILE"; green "Removed $LISTEN_FILE"; fi
  pkill -x voyager-sky 2>/dev/null && green "Stopped voyager-sky (drag mode)" || true
  if systemctl --user disable --now "$UNIT" 2>/dev/null; then green "Stopped and disabled $UNIT"; fi
  if [[ -f "$UNIT_FILE" ]]; then rm -f "$UNIT_FILE"; green "Removed $UNIT_FILE"; fi
  if [[ ! -f "$OWN_UNIT_FILE" ]] && latest_backup "$OWN_UNIT_FILE" >/dev/null; then
    restore_latest "$OWN_UNIT_FILE"
    echo "Your own $UNIT is back but not enabled. Enable it: systemctl --user enable --now $UNIT"
  fi
  systemctl --user daemon-reload
  if [[ -f "$SKY_CMD" ]]; then rm -f "$SKY_CMD"; green "Removed $SKY_CMD"; fi
  echo "The sky data stays in $VOYAGER_DATA and your view and wallpaper in $VOYAGER_STATE. Remove any voyager-sky toggle keybind from hyprland.lua by hand."
}

parse_option --restore -- "$@"
require_user
if [[ "$OPT" == --restore ]]; then restore; exit; fi

check_deps "$SRC/deps"

# awww.service starts with graphical-session.target and needs WAYLAND_DISPLAY in
# the systemd user environment. A session manager (e.g. uwsm) provides both;
# plain `Hyprland` from a TTY does not, and the unit would silently never start.
if ! systemctl --user is-active -q graphical-session.target \
   || ! systemctl --user show-environment | grep -q '^WAYLAND_DISPLAY='; then
  red "No systemd graphical session (graphical-session.target inactive or WAYLAND_DISPLAY not exported)."
  echo "Start Hyprland through uwsm (uwsm start hyprland.desktop), then re-run this script."
  exit 1
fi

echo "Building voyager-sky (the first build takes a few minutes)..."
cargo build --release --locked --quiet --manifest-path "$SRC/voyager-sky/Cargo.toml"

# a running listen or drag mode would keep the old binary (and drag mode would write
# over the new wallpaper): stop both; the listener service starts again at the end
systemctl --user stop "$LISTEN_UNIT" 2>/dev/null || true
pkill -x voyager-sky 2>/dev/null && sleep 1 || true

require_lfs_files "$SRC"/sky/*.png "$SRC"/sky/figures/*.png
install -D -m 755 "$SRC/voyager-sky/target/release/voyager-sky" "$SKY_CMD"
(cd "$SRC/sky" && find . -type f -exec install -D -m 644 {} "$VOYAGER_DATA/sky/{}" \;)    # every file, as check.sh checks
echo "Installed $SKY_CMD and its sky data to $VOYAGER_DATA/sky"

# point ExecStart at wherever awww-daemon is installed (/usr/bin, ~/.local/bin, ~/.cargo/bin, ...)
unit="$(mktemp)"; trap 'rm -f "$unit"' EXIT
daemon="$(command -v awww-daemon)"
daemon="${daemon//\\/\\\\}"; daemon="${daemon//#/\\#}"; daemon="${daemon//&/\\&}"
sed "s#^ExecStart=/usr/bin/awww-daemon#ExecStart=$daemon#" "$SRC/$UNIT" > "$unit"
if [[ -f "$OWN_UNIT_FILE" ]]; then
  backup_file "$OWN_UNIT_FILE" "$unit"
  systemctl --user disable -q "$UNIT"      # else its enable link keeps pointing at the old file
  rm -f "$OWN_UNIT_FILE"
fi
install -D -m 644 "$unit" "$UNIT_FILE"
systemctl --user daemon-reload
systemctl --user enable --now "$UNIT"

for _ in {1..20}; do awww query >/dev/null 2>&1 && break; sleep 0.25; done
awww query >/dev/null 2>&1 || { red "awww-daemon did not come up — see: journalctl --user -u $UNIT"; exit 1; }

# render wallpaper.png and lock.png for your largest monitor from the saved view
# (Voyager 1 in the middle if there is none yet), and show it
[[ -f "$VOYAGER_STATE/view.json" ]] || echo "No saved view yet: Voyager 1 goes in the middle."
"$SKY_CMD" apply
green "Showing $VOYAGER_STATE/wallpaper.png"

# drag mode's listener, as a user service beside awww: on at every login, restarted now
install -D -m 644 "$SRC/$LISTEN_UNIT" "$LISTEN_FILE"
systemctl --user daemon-reload
systemctl --user enable -q "$LISTEN_UNIT"
systemctl --user restart "$LISTEN_UNIT"
green "Started $LISTEN_UNIT (drag mode: hold the left button on empty desktop)"

# a listen started by Hyprland too would race the service at login: one of them exits
if [[ -f "$HYPR_CONF" ]] && grep -n 'voyager-sky listen' "$HYPR_CONF" | grep -v '^[0-9]*:\s*--'; then
  red "$HYPR_CONF still starts voyager-sky listen (lines above): remove it, $LISTEN_UNIT starts it now."
fi

echo
echo "From the keyboard: bind a key to \"$SKY_CMD toggle\" (Esc or toggle again sets the wallpaper)"
echo "Undo:        ./awww/install.sh --restore"

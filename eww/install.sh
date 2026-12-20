#!/usr/bin/env bash
# Install the eww bar: copy this folder to $XDG_CONFIG_HOME/eww, reload eww in place,
# and run `bars.sh watch` as a systemd user service started with the graphical session
# (restarted here on every run). Also writes voyager's Hyprland keybinds to
# $XDG_CONFIG_HOME/hypr/voyager.lua, which hyprland.lua loads.
#
#   ./eww/install.sh              install / update (moves an eww config of your own aside)
#   ./eww/install.sh --no-camera  the same, without the webcam button; later updates keep it out
#   ./eww/install.sh --camera     the same, with the webcam button back (the default)
#   ./eww/install.sh --restore    remove voyager's bar, its service and voyager.lua, and put
#                                 your config (and any voyager.lua of your own) back
#
# Edit the bar in this repo: an update overwrites voyager's files without a backup.
# Docs: eww/eww.md

set -euo pipefail

SRC="$(dirname "$(readlink -f "$0")")"
# shellcheck source=../lib/common.sh
source "$SRC/../lib/common.sh"

DEST="$CONFIG_HOME/eww"
UNIT=voyager-bars.service
UNIT_FILE="$SYSTEMD_USER/$UNIT"
HYPR_DROPIN="$CONFIG_HOME/hypr/voyager.lua"

# voyager's eww.scss has always started with this
is_voyager() { [[ "$(head -1 "$DEST/eww.scss" 2>/dev/null)" == "// voyager"* ]]; }

# Reload in place, never restart: the eww process (and the systray it holds) stays,
# so tray icons are left alone, and eww reopens the bars itself. `eww reload` prints
# config errors. eww waits only 100 ms for the daemon's answer: "Error reading
# response from server" means it answered late, not that it failed.
reload() {
  local out
  if ! out=$(eww reload 2>&1) && [[ "$out" != *"Error reading response from server"* ]]; then
    printf '%s\n' "$out"
    return 1
  fi
}

restore() {
  local f extra=() files=()
  is_voyager || { red "$DEST is not voyager's: nothing to undo."; exit 1; }
  mapfile -t files < <(cd "$SRC" && printf '%s\n' *.yuck eww.scss scripts/*.sh
                       cd "$SRC/icons" && printf 'assets/%s\n' */*.png)
  if latest_backup "$DEST" >/dev/null; then
    # your config goes back as a whole folder, so nothing else may be left in this one
    while IFS= read -r f; do
      [[ " ${files[*]} " == *" $f "* ]] || extra+=("$f")
    done < <(cd "$DEST" && find . ! -type d -printf '%P\n')
    if (( ${#extra[@]} )); then
      red "$DEST also holds files that are not voyager's: ${extra[*]}"
      echo "Move them away, then run this again. Nothing was changed."
      exit 1
    fi
  fi
  if systemctl --user disable --now "$UNIT" 2>/dev/null; then green "Stopped and disabled $UNIT"; fi
  if [[ -f "$UNIT_FILE" ]]; then rm -f "$UNIT_FILE"; green "Removed $UNIT_FILE"; fi
  systemctl --user daemon-reload
  if [[ -f "$HYPR_DROPIN" ]]; then rm -f "$HYPR_DROPIN"; green "Removed $HYPR_DROPIN"; fi
  if latest_backup "$HYPR_DROPIN" >/dev/null; then restore_latest "$HYPR_DROPIN"; fi
  eww ping >/dev/null 2>&1 && { eww close-all || true; }   # a late answer is not a failure, see reload
  rm -f "$THEME_HOOKS/eww"
  (cd "$DEST" && rm -f "${files[@]}")
  find "$DEST" -depth -type d -empty -delete
  green "Removed voyager's bar from $DEST"
  if latest_backup "$DEST" >/dev/null; then
    restore_latest "$DEST"
    if eww ping >/dev/null 2>&1; then
      reload || { red "eww did not reload your config: see the error above."; exit 1; }
      green "Reloaded eww"
    fi
  fi
  echo "hyprland.lua's pcall(dofile, ...) of voyager.lua can stay: without the file it does nothing."
}

# install_unit: voyager-bars.service, with ExecStart pointing at $DEST; enabled, and
# restarted now when there is a graphical session to run in.
install_unit() {
  local unit line exec="$DEST/scripts/bars.sh"
  exec="${exec//\\/\\\\}"; exec="${exec//\"/\\\"}"; exec="${exec//%/%%}"   # systemd quoting
  unit="$(mktemp)"
  while IFS= read -r line; do
    [[ "$line" == ExecStart=* ]] && line="ExecStart=\"$exec\" watch"
    printf '%s\n' "$line"
  done < "$SRC/$UNIT" > "$unit"
  install -D -m 644 "$unit" "$UNIT_FILE"
  rm -f "$unit"
  systemctl --user daemon-reload
  systemctl --user enable -q "$UNIT"
  if systemctl --user is-active -q graphical-session.target \
     && systemctl --user show-environment | grep -q '^HYPRLAND_INSTANCE_SIGNATURE='; then
    # a watcher started some other way (hyprland.lua, a terminal) holds the lock and the
    # service's would exit: stop it. The eww daemon and its bars stay.
    pkill -f -- "eww/scripts/bars.sh watch" 2>/dev/null && sleep 0.5 || true
    systemctl --user restart "$UNIT"
    green "Started $UNIT (the bar starts with every graphical session)"
  else
    yellow "  ! No systemd graphical session with Hyprland: $UNIT is enabled but does not run."
    echo "    Start Hyprland through uwsm (uwsm start hyprland.desktop); the bar then starts with it."
  fi
}

# install_dropin: voyager's keybinds, for hyprland.lua to load. A voyager.lua that is
# not voyager's is backed up first.
install_dropin() {
  backup_file "$HYPR_DROPIN" "$SRC/voyager.lua"
  install -D -m 644 "$SRC/voyager.lua" "$HYPR_DROPIN"
  echo "Installed $HYPR_DROPIN (keybinds: Super+G bar, Super+H power menu, Super+T light/dark)"
  local dup
  dup=$(hypr_lines "$HYPR_KEYS")
  [[ -z "$dup" ]] || yellow "  ! hyprland.lua binds these too (line $dup): remove them, or each key runs twice"
  if [[ -n "$(hypr_lines 'voyager\.lua')" ]]; then
    if command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1; then green "Reloaded Hyprland"; fi
  else
    yellow "  ! hyprland.lua does not load voyager.lua yet. Add this line to it:"
    echo '    pcall(dofile, (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/voyager.lua")'
  fi
}

parse_option --camera --no-camera --restore -- "$@"
require_user
if [[ "$OPT" == --restore ]]; then restore; exit; fi

command -v eww >/dev/null || { red "eww is not on PATH. Install it (AUR: eww) and put it on PATH."; exit 1; }
check_deps "$SRC/deps"

require_lfs_files "$SRC"/icons/*/*.png
# the webcam button: the option given, else what the installed bar has, else on
case "$OPT" in
  --camera)    camera=on ;;
  --no-camera) camera=off ;;
  *) if is_voyager && grep -qF '(defvar camera_button false)' "$DEST/options.yuck" 2>/dev/null; then camera=off; else camera=on; fi ;;
esac
if [[ -n "$(ls -A "$DEST" 2>/dev/null)" ]] && ! is_voyager; then backup_dir "$DEST"; fi
install -d "$DEST/scripts" "$DEST/assets/light" "$DEST/assets/dark"
install -m 644 "$SRC"/*.yuck "$SRC"/eww.scss "$DEST"/
if [[ $camera == off ]]; then
  sed -i 's/(defvar camera_button true)/(defvar camera_button false)/' "$DEST/options.yuck"
fi
install -m 755 "$SRC"/scripts/*.sh "$DEST/scripts"/
install -m 644 "$SRC"/icons/light/*.png "$DEST/assets/light"/
install -m 644 "$SRC"/icons/dark/*.png "$DEST/assets/dark"/
install_theme_hook eww "$SRC/theme-hook.sh"
echo "Installed the bar to $DEST ($(read_mode) mode)"
if [[ $camera == on ]]; then echo "Webcam button: on (leave it out: ./eww/install.sh --no-camera)"
else echo "Webcam button: off (put it back: ./eww/install.sh --camera)"; fi

if eww ping >/dev/null 2>&1; then
  reload || { red "The bar did not reload: fix the error above, then run this again."; exit 1; }
  green "Reloaded the bar"
fi
install_unit
install_dropin
echo "Undo:  ./eww/install.sh --restore"

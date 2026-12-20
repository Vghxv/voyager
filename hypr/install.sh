#!/usr/bin/env bash
# Install voyager's Hyprland config: hyprland.lua (look, keys, rules, autostart) and
# hypridle.conf, both in $XDG_CONFIG_HOME/hypr. hyprland.lua loads your own
# user.lua last. Enables hypridle.service and reloads a running Hyprland.
#
#   ./hypr/install.sh            install / update (backs up a hyprland.lua or hypridle.conf of your own)
#   ./hypr/install.sh --restore  put those backups back (or remove voyager's files)
#
# Docs: hypr/hypr.md

set -euo pipefail

SRC="$(dirname "$(readlink -f "$0")")"
# shellcheck source=../lib/common.sh
source "$SRC/../lib/common.sh"

IDLE="$CONFIG_HOME/hypr/hypridle.conf"
IDLE_UNIT=hypridle.service
CURSOR=BreezeX-RosePine-Linux
HYPRCURSOR=rose-pine-hyprcursor

is_voyagers() { [[ "$(head -1 "$1" 2>/dev/null)" == @("# voyager"|"-- voyager")* ]]; }

in_hyprland() { command -v hyprctl >/dev/null && hyprctl monitors >/dev/null 2>&1; }

# reload_hyprland: reload a running Hyprland and print any config errors.
reload_hyprland() {
  local errs
  in_hyprland || return 0
  hyprctl reload >/dev/null
  errs=$(hyprctl configerrors 2>/dev/null | grep -v '^[[:space:]]*$' || true)
  if [[ -n "$errs" ]]; then
    red "Hyprland reports config errors:"
    printf '%s\n' "$errs"
    return 1
  fi
  green "Reloaded Hyprland"
}

# restart_idle: hypridle reads its config only at start
restart_idle() {
  if systemctl --user is-active -q graphical-session.target; then
    systemctl --user restart "$IDLE_UNIT" && green "Restarted $IDLE_UNIT"
  else
    yellow "  ! No systemd graphical session: $IDLE_UNIT starts with the next one (Hyprland through uwsm)"
  fi
}

restore() {
  local f
  rm -f "$THEME_HOOKS/hypr"
  for f in "$HYPR_CONF" "$IDLE"; do
    if is_voyagers "$f"; then rm -f "$f"; green "Removed voyager's $f"; fi
    if latest_backup "$f" >/dev/null; then restore_latest "$f"; fi
  done
  [[ -f "$HYPR_CONF" ]] || yellow "No hyprland.lua is left: write one before Hyprland starts again."
  reload_hyprland || true
  if [[ -f "$IDLE" ]]; then restart_idle; else yellow "No hypridle.conf is left: hypridle does nothing until you write one."; fi
  echo "$IDLE_UNIT stays enabled; disable it if you do not want it: systemctl --user disable --now $IDLE_UNIT"
  [[ -f "$HYPR_USER" ]] && echo "$HYPR_USER is yours and stays."
  return 0
}

parse_option --restore -- "$@"
require_user
if [[ "$OPT" == --restore ]]; then restore; exit; fi

check_deps "$SRC/deps"
has_cursor_theme "$CURSOR" || yellow "Missing (the default cursor shows instead): the $CURSOR cursor theme, AUR package rose-pine-cursor"
has_hyprcursor_theme "$HYPRCURSOR" || yellow "Missing (Hyprland falls back to the $CURSOR cursor): the $HYPRCURSOR hyprcursor theme, AUR package rose-pine-hyprcursor"

backup_file "$HYPR_CONF" "$SRC/hyprland.lua"
install -D -m 644 "$SRC/hyprland.lua" "$HYPR_CONF"
backup_file "$IDLE" "$SRC/hypridle.conf"
install -D -m 644 "$SRC/hypridle.conf" "$IDLE"
echo "Installed $HYPR_CONF and $IDLE"
if [[ -f "$HYPR_USER" ]]; then echo "Your $HYPR_USER is loaded last."
else echo "No $HYPR_USER: create it for your own monitors, keys and apps (see hypr/hypr.md)."; fi

reload_hyprland || { red "Fix the errors above (in user.lua, or re-run this), then: hyprctl reload"; exit 1; }
# the border colours follow light/dark: the hook needs the reloaded config
install_theme_hook hypr "$SRC/theme-hook.sh"

systemctl --user enable -q "$IDLE_UNIT"
restart_idle

echo
echo "Undo:  ./hypr/install.sh --restore"

#!/usr/bin/env bash
# Check the installed eww bar. Read-only; ./doctor.sh runs this.
# Docs: eww/eww.md#if-it-breaks

set -uo pipefail   # no -e: every check runs, failures are reported

SRC="$(dirname "$(readlink -f "$0")")"
# shellcheck source=../lib/common.sh
source "$SRC/../lib/common.sh"
DEST="$CONFIG_HOME/eww"
UNIT=voyager-bars.service
START="systemctl --user restart $UNIT   (errors: $VOYAGER_STATE/eww.log, journalctl --user -u $UNIT -n 20)"
FIX="./eww/install.sh"

[[ -f "$DEST/eww.yuck" ]] || not_installed "$FIX"

if command -v eww >/dev/null; then pass "eww is on PATH"
else fail "eww not found" "install eww (AUR) and put it on PATH"; fi
check_deps_report "$SRC/deps" "bar"

# pactl on PATH is not enough: the volume and mic cells need a sound server that answers.
if command -v pactl >/dev/null; then
  if timeout 3 pactl info >/dev/null 2>&1; then pass "the sound server answers pactl"
  else fail "the sound server does not answer pactl: the volume and mic cells stay empty" \
    "sudo pacman -S --needed pipewire-pulse && systemctl --user enable --now pipewire-pulse.socket"; fi
fi

cd "$SRC" || exit 1
files=()
for f in *.yuck eww.scss scripts/*.sh; do [[ $f == options.yuck ]] || files+=("$f"); done
check_files "config and scripts" "$FIX" "$SRC" "$DEST" "${files[@]}"
# options.yuck holds the installer's choices, so it matches the repo once they are set back
if sed 's/(defvar camera_button false)/(defvar camera_button true)/' "$DEST/options.yuck" 2>/dev/null | cmp -s - "$SRC/options.yuck"; then
  if grep -qF '(defvar camera_button false)' "$DEST/options.yuck"; then pass "webcam button: off (./eww/install.sh --camera adds it)"
  else pass "webcam button: on (./eww/install.sh --no-camera leaves it out)"; fi
else
  fail "options.yuck: missing or changed" "$FIX"
fi
cd "$SRC/icons" || exit 1
check_files "icons" "$FIX" "$SRC/icons" "$DEST/assets" light/*.png dark/*.png
check_same "$SRC/theme-hook.sh" "$THEME_HOOKS/eww" "$FIX"

# the service that starts the bar
if [[ ! -f "$SYSTEMD_USER/$UNIT" ]]; then fail "$UNIT is missing, so the bar does not start at login" "$FIX"
elif ! systemctl --user is-enabled -q "$UNIT" 2>/dev/null; then fail "$UNIT is not enabled" "$FIX"
else pass "$UNIT is enabled"; fi
if ! systemctl --user is-active -q graphical-session.target; then
  fail "graphical-session.target is not active, so $UNIT never starts" "start Hyprland through uwsm: uwsm start hyprland.desktop"
elif systemctl --user is-active -q "$UNIT"; then pass "$UNIT is running"
else fail "$UNIT is not running" "$START"; fi

# hyprland.lua: loads voyager.lua, and leaves the watcher and voyager's keys to voyager
check_same "$SRC/voyager.lua" "$CONFIG_HOME/hypr/voyager.lua" "$FIX"
if [[ -f "$HYPR_CONF" ]]; then
  if [[ -n "$(hypr_lines 'voyager\.lua')" ]]; then pass "hyprland.lua loads voyager.lua"
  else fail "hyprland.lua does not load voyager.lua, so Super+G, Super+H and Super+T do nothing" \
    "add to hyprland.lua: pcall(dofile, (os.getenv(\"XDG_CONFIG_HOME\") or os.getenv(\"HOME\") .. \"/.config\") .. \"/hypr/voyager.lua\")"; fi
  # a second watcher would race the service at login: one of them exits
  lines=$(hypr_lines 'bars\.sh watch')
  if [[ -n "$lines" ]]; then fail "$HYPR_CONF also starts bars.sh watch (line $lines)" "remove it: $UNIT starts it"
  else pass "hyprland.lua leaves bars.sh watch to $UNIT"; fi
  lines=$(hypr_lines "$HYPR_KEYS")
  if [[ -n "$lines" ]]; then fail "$HYPR_CONF binds what voyager.lua binds (line $lines), so each key runs twice" "remove those binds"
  else pass "hyprland.lua leaves voyager's keybinds to voyager.lua"; fi
fi

if ! eww ping >/dev/null 2>&1; then
  fail "eww daemon is not running" "$START"
elif ! command -v hyprctl >/dev/null || ! hyprctl monitors -j >/dev/null 2>&1; then
  info "not inside Hyprland: skipped the per-monitor bar check"
else
  open=$(eww active-windows 2>/dev/null)
  missing=()
  mapfile -t monitors < <(hyprctl monitors -j | jq -r '.[].name')
  for m in "${monitors[@]}"; do
    grep -qF "bar-$m:" <<<"$open" || missing+=("$m")
  done
  if (( ${#missing[@]} )); then fail "no bar on: ${missing[*]}" "$START"
  else pass "a bar is open on every monitor"; fi
fi

run_checks

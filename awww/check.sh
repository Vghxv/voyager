#!/usr/bin/env bash
# Check the installed wallpaper, voyager-sky and the awww service. Read-only; ./doctor.sh runs this.
# Docs: awww/awww.md#if-it-breaks

set -uo pipefail   # no -e: every check runs, failures are reported

SRC="$(dirname "$(readlink -f "$0")")"
# shellcheck source=../lib/common.sh
source "$SRC/../lib/common.sh"
UNIT=awww.service
FIX="./awww/install.sh"
SKY="$BIN_DIR/voyager-sky"

[[ -f "$SYSTEMD_USER/$UNIT" ]] || not_installed "$FIX"

check_deps_report "$SRC/deps" "awww"
cd "$SRC/sky" || exit 1
mapfile -t sky_files < <(find . -type f -printf '%P\n' | sort)
check_files "sky data" "$FIX" "$SRC/sky" "$VOYAGER_DATA/sky" "${sky_files[@]}"

if [[ -x "$SKY" ]] && "$SKY" --version >/dev/null 2>&1; then pass "voyager-sky runs ($("$SKY" --version))"
else fail "voyager-sky is missing or does not run" "$FIX"; fi

missing=()
for f in wallpaper.png lock.png view.json; do [[ -s "$VOYAGER_STATE/$f" ]] || missing+=("$f"); done
if (( ${#missing[@]} )); then fail "missing in $VOYAGER_STATE: ${missing[*]}" "$SKY apply"
else pass "wallpaper.png, lock.png and view.json are there"; fi

if systemctl --user is-active -q graphical-session.target; then pass "systemd graphical session is up"
else fail "graphical-session.target is not active, so awww.service never starts" "start Hyprland through uwsm: uwsm start hyprland.desktop"; fi

if systemctl --user is-enabled -q "$UNIT" 2>/dev/null; then pass "$UNIT is enabled"
else fail "$UNIT is not enabled" "$FIX"; fi
if systemctl --user is-active -q "$UNIT"; then pass "$UNIT is running"
else fail "$UNIT is not running" "systemctl --user restart $UNIT   (why: journalctl --user -u $UNIT -n 20)"; fi

if awww query >/dev/null 2>&1; then pass "awww answers"
else fail "awww-daemon does not answer" "systemctl --user restart $UNIT"; fi

LISTEN_UNIT=voyager-sky.service
if systemctl --user is-enabled -q "$LISTEN_UNIT" 2>/dev/null; then pass "$LISTEN_UNIT is enabled"
else fail "$LISTEN_UNIT is not enabled, so drag mode's long-press does nothing" "$FIX"; fi
if systemctl --user is-active -q "$LISTEN_UNIT"; then pass "$LISTEN_UNIT is running"
else fail "$LISTEN_UNIT is not running" "systemctl --user restart $LISTEN_UNIT   (why: journalctl --user -u $LISTEN_UNIT -n 20)"; fi

# a listen started by Hyprland too would race the service at login: one of them exits
HYPR_CONF="$CONFIG_HOME/hypr/hyprland.lua"
if [[ -f "$HYPR_CONF" ]]; then
  lines=$(grep -n 'voyager-sky listen' "$HYPR_CONF" | grep -v '^[0-9]*:\s*--' | cut -d: -f1 | paste -sd,)
  if [[ -n "$lines" ]]; then fail "$HYPR_CONF also starts voyager-sky listen (line $lines)" "remove it: $LISTEN_UNIT starts it"
  else pass "hyprland.lua leaves voyager-sky listen to $LISTEN_UNIT"; fi
fi

run_checks

#!/usr/bin/env bash
# Check voyager's Hyprland config and hypridle. Read-only; ./doctor.sh runs this.
# Docs: hypr/hypr.md#if-it-breaks

set -uo pipefail   # no -e: every check runs, failures are reported

SRC="$(dirname "$(readlink -f "$0")")"
# shellcheck source=../lib/common.sh
source "$SRC/../lib/common.sh"
FIX="./hypr/install.sh"
IDLE="$CONFIG_HOME/hypr/hypridle.conf"
IDLE_UNIT=hypridle.service
CURSOR=BreezeX-RosePine-Linux
HYPRCURSOR=rose-pine-hyprcursor

[[ "$(head -1 "$HYPR_CONF" 2>/dev/null)" == "-- voyager"* ]] || not_installed "$FIX"

check_deps_report "$SRC/deps" "hypr"
if has_cursor_theme "$CURSOR"; then pass "cursor theme $CURSOR is installed"
else fail "cursor theme $CURSOR is missing: the default cursor shows instead" "install rose-pine-cursor from the AUR"; fi
if has_hyprcursor_theme "$HYPRCURSOR"; then pass "hyprcursor theme $HYPRCURSOR is installed"
else fail "hyprcursor theme $HYPRCURSOR is missing: Hyprland falls back to the $CURSOR cursor" "install rose-pine-hyprcursor from the AUR"; fi

check_same "$SRC/hyprland.lua" "$HYPR_CONF" "$FIX"
check_same "$SRC/hypridle.conf" "$IDLE" "$FIX   (or --restore for your own)"
check_same "$SRC/theme-hook.sh" "$THEME_HOOKS/hypr" "$FIX"
if [[ -f "$HYPR_USER" ]]; then info "${HYPR_USER/#$HOME/\~} is yours: loaded last"
else info "no ${HYPR_USER/#$HOME/\~}: voyager's defaults only"; fi

if ! command -v hyprctl >/dev/null || ! hyprctl monitors >/dev/null 2>&1; then
  info "not inside Hyprland: skipped the config-error check"
else
  errs=$(hyprctl configerrors 2>/dev/null | grep -v '^[[:space:]]*$' | head -3 | paste -sd' ')
  if [[ -n "$errs" ]]; then fail "Hyprland reports config errors: $errs" "fix them (often in user.lua), then: hyprctl reload"
  else pass "Hyprland loaded the config without errors"; fi
fi

if systemctl --user is-enabled -q "$IDLE_UNIT" 2>/dev/null; then pass "$IDLE_UNIT is enabled"
else fail "$IDLE_UNIT is not enabled, so the screen never locks when idle" "$FIX"; fi
if systemctl --user is-active -q "$IDLE_UNIT"; then pass "$IDLE_UNIT is running"
else fail "$IDLE_UNIT is not running" "systemctl --user restart $IDLE_UNIT   (why: journalctl --user -u $IDLE_UNIT -n 20)"; fi

run_checks

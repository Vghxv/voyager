#!/usr/bin/env bash
# Check the installed hyprlock theme. Read-only; ./doctor.sh runs this.
# Docs: hyprlock/hyprlock.md#if-it-breaks

set -uo pipefail   # no -e: every check runs, failures are reported

SRC="$(dirname "$(readlink -f "$0")")"
# shellcheck source=../lib/common.sh
source "$SRC/../lib/common.sh"
FIX="./hyprlock/install.sh"
CONF="$HOME/.config/hypr/hyprlock.conf"

[[ -f "$CONF" ]] && grep -q '^# voyager' "$CONF" || not_installed "$FIX"

check_deps_report "$SRC/deps" "hyprlock"
check_same "$SRC/hyprlock.conf" "$CONF" "$FIX   (or --restore for your own)"
check_files "probe files" "$FIX" "$SRC" "$VOYAGER_DATA" probe.png

if [[ -s "$VOYAGER_STATE/lock.png" ]]; then pass "lock.png (the background) is there"
else info "no $VOYAGER_STATE/lock.png: the background is plain navy"; fi

run_checks

#!/usr/bin/env bash
# Open the bar on every monitor: one `bar` window per monitor, id bar-<name>.
#
#   bars.sh          open a bar on each monitor, close bars of monitors that are gone
#   bars.sh toggle   close every bar if any is open, else open them
#   bars.sh watch    open them, then follow monitor hotplug (voyager-bars.service runs
#                    this; a second watch exits with status 3)
#   bars.sh restart  ask eww to quit, then start it and open the bars again. Nothing
#                    is ever killed: if eww does not quit, it says so and stops.
#
# The daemon started here writes to $EWW_LOG, the run before to $EWW_LOG.old.
#
# Needs: eww on PATH, hyprctl, jq, socat (watch).
# Docs:  eww/eww.md#start

source "$(dirname "$0")/lib.sh"

die() { log "$*"; exit 1; }
command -v eww >/dev/null || die "eww is not on PATH"
hyprctl monitors -j >/dev/null 2>&1 || die "no Hyprland session here — run it from inside Hyprland"

ARGS="${*:-}"

monitors() { hyprctl monitors -j | jq -r '.[].name'; }
open_bars() { timeout 3 eww active-windows | sed -n 's/^\(bar-[^:]*\):.*/\1/p'; }

# eww logs to its own file only when started from a terminal; from here its output
# would be lost, so it goes to $EWW_LOG (the previous run kept as .old).
start_daemon() {
  mkdir -p "${EWW_LOG%/*}"
  [[ -f "$EWW_LOG" ]] && mv -f "$EWW_LOG" "$EWW_LOG.old"
  echo "--- $(date '+%F %T') eww daemon started by ${0##*/} $ARGS" >"$EWW_LOG"
  # the daemon outlives this script: it must not keep watch's event pipe (8) or lock (9)
  eww daemon >>"$EWW_LOG" 2>&1 </dev/null 8<&- 9>&-
  for _ in {1..10}; do eww_running && break; sleep 0.2; done
  eww_running || die "the eww daemon did not start — see: $EWW_LOG"
}

# Start eww if it is not running (a lone `eww open` would start one that logs
# nowhere), then set the light/dark mode before any bar opens (see `theme` in
# var.yuck). voyager-theme knows the mode; eww/install.sh installs it.
ensure_daemon() {
  local mode
  eww_running || start_daemon
  mode=$("$HOME/.local/bin/voyager-theme") || die "voyager-theme does not run — run ./eww/install.sh"
  [[ "$(eww get theme 2>/dev/null)" == "$mode" ]] || eww update theme="$mode"
}

sync_bars() {
  local mons id m
  ensure_daemon
  mapfile -t mons < <(monitors)
  for id in $(open_bars); do
    printf '%s\n' "${mons[@]}" | grep -qxF "${id#bar-}" || eww close "$id"
  done
  # --no-daemonize: eww waits only 100 ms for an answer, and `open` takes a late one
  # (e.g. right after a reload) for "no daemon" and starts a second one
  for m in "${mons[@]}"; do
    open_bars | grep -qxF "bar-$m" ||
      eww open --no-daemonize bar --id "bar-$m" --screen "$m" --arg "monitor=$m"
  done
}

# Ask eww to quit and wait up to 5 s for it. Returns 1 if it is still there.
stop_eww() {
  eww_running || return 0
  timeout 5 eww kill >/dev/null 2>&1
  for _ in {1..25}; do eww_running || return 0; sleep 0.2; done
  return 1
}

case "${1:-}" in
  "") sync_bars ;;
  restart)
    if ! stop_eww; then
      echo "--- $(date '+%F %T') ${0##*/} restart: eww did not quit; nothing was killed" >>"$EWW_LOG" 2>/dev/null
      die "eww did not quit, so it was not restarted (nothing was killed). Its log: $EWW_LOG"
    fi
    sync_bars ;;
  toggle)
    ensure_daemon
    mapfile -t ids < <(open_bars)
    if (( ${#ids[@]} )); then eww close "${ids[@]}"; else sync_bars; fi ;;
  watch)
    # one watcher per session: two would race each other on every hotplug
    # (an eww daemon started before bars.sh closed fd 9 still holds the old
    # voyager-bars-watch.lock, hence the new name)
    exec 9>"$XDG_RUNTIME_DIR/voyager-bars.lock"
    flock -n 9 || { log "another 'bars.sh watch' is already running"; exit 3; }
    sync_bars
    [[ -S "$(hypr_socket)" ]] || die "Hyprland event socket not found ($(hypr_socket)) — hotplug will not be followed"
    # the loop runs in this shell, not a pipeline's subshell, so on SIGTERM (systemd
    # stops only this process) nothing of the watcher is left but socat, killed here
    exec 8< <(hypr_events)
    trap 'kill $! 2>/dev/null; exit 0' TERM INT
    while read -r line <&8; do
      # give Hyprland a moment to finish setting the monitor up
      case "$line" in monitoradded'>>'*|monitorremoved'>>'*) sleep 0.5; sync_bars ;; esac
    done
    die "Hyprland's event stream ended" ;;
  *) echo "usage: $0 [toggle|watch|restart]" >&2; exit 1 ;;
esac

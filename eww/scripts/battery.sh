#!/usr/bin/env bash
# Print the system battery as JSON for the bar:
#   {"name":"BAT0","estimate":"Depleted in - 3h:12m"}
# name: its key in EWW_BATTERY (BAT0, BAT1, CMB0, ...), "" on machines without one.
#   Skips peripheral batteries (mice, keyboards: scope=Device), which EWW_BATTERY
#   also lists.
# estimate: time until empty or full for the tooltip, or the battery's status when
#   it is neither charging nor discharging ("Full", "Not charging"). Reads energy_*
#   (or charge_*) from sysfs.

name=""
for p in /sys/class/power_supply/*; do
  [[ "$(cat "$p/type" 2>/dev/null)" == Battery ]] || continue
  [[ "$(cat "$p/scope" 2>/dev/null)" == Device ]] && continue
  name=${p##*/}
  break
done

out() { printf '{"name":"%s","estimate":"%s"}\n' "$name" "$1"; exit 0; }
[[ -n "$name" ]] || out "No battery"
BAT=/sys/class/power_supply/$name

# num <file>: its value as a positive whole number (some drivers report a negative
# current while discharging), 0 if missing or not a number.
num() {
  local v
  v=$(cat "$1" 2>/dev/null)
  v="${v#-}"
  [[ "$v" =~ ^[0-9]+$ ]] && echo "$v" || echo 0
}

status=$(cat "$BAT/status" 2>/dev/null || echo Unknown)
if [[ -e "$BAT/energy_now" ]]; then   # µWh and µW
  now=$(num "$BAT/energy_now") full=$(num "$BAT/energy_full") rate=$(num "$BAT/power_now")
else                                  # µAh and µA
  now=$(num "$BAT/charge_now") full=$(num "$BAT/charge_full") rate=$(num "$BAT/current_now")
fi

case "$status" in
  Discharging) left=$now label="Depleted in" ;;
  Charging)    left=$(( full > now ? full - now : 0 )) label="Fully Charged in" ;;
  *)           out "$status" ;;
esac
(( rate > 0 )) || out "$status"   # no rate reported yet

t=$(( left * 3600 / rate ))
out "$(printf '%s - %dh:%02dm' "$label" $(( t / 3600 )) $(( t % 3600 / 60 )))"

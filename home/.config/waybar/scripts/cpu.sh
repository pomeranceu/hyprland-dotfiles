#!/usr/bin/env bash
# shellcheck source=sparkline.sh
source "$HOME/.config/waybar/scripts/sparkline.sh"
export LC_ALL=C

read -r _ user nice system idle iowait irq softirq steal _ _ < /proc/stat
total=$((user+nice+system+idle+iowait+irq+softirq+steal))
idle=$((idle+iowait))
state="$HOME/.cache/waybar-cpu-state"
old_total=$total old_idle=$idle
[[ -r "$state" ]] && read -r old_total old_idle < "$state"
dt=$((total-old_total))
di=$((idle-old_idle))
usage=0
(( dt > 0 )) && usage=$(((dt-di)*100/dt))
(( usage < 0 )) && usage=0
(( usage > 100 )) && usage=100
printf '%s %s\n' "$total" "$idle" > "$state"
graph=$(make_graph "$usage" "$HOME/.cache/waybar-cpu-history")
printf '{"text":" %s%%","percentage":%s,"tooltip":"CPU: %s%%\\n%s"}\n' "$usage" "$usage" "$usage" "$graph"

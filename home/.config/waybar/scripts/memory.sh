#!/usr/bin/env bash
# shellcheck source=sparkline.sh
source "$HOME/.config/waybar/scripts/sparkline.sh"
export LC_ALL=C
read -r total available < <(awk '/^MemTotal:/ {t=$2} /^MemAvailable:/ {a=$2} END {print t,a}' /proc/meminfo)
if [[ -z "$total" || "$total" -eq 0 ]]; then
  echo '{"text":"RAM n/a","percentage":0}'
  exit 0
fi
used=$((total-available))
percent=$((used*100/total))
used_gib=$(awk -v n="$used" 'BEGIN {printf "%.1f",n/1048576}')
total_gib=$(awk -v n="$total" 'BEGIN {printf "%.1f",n/1048576}')
graph=$(make_graph "$percent" "$HOME/.cache/waybar-memory-history")
printf '{"text":"󰘚 %s%%","percentage":%s,"tooltip":"RAM: %s / %s GiB\\n%s"}\n' "$percent" "$percent" "$used_gib" "$total_gib" "$graph"

#!/usr/bin/env bash
# shellcheck source=sparkline.sh
source "$HOME/.config/waybar/scripts/sparkline.sh"
export LC_ALL=C
temp=$(sensors 2>/dev/null | awk '
/(TC0P|TC0D|TC0E|Package id 0|Core 0|Tctl|Tdie|CPU Temperature|CPU Temp):/ {
 if (match($0,/[+][0-9]+([.][0-9]+)?°C/)) {
  print substr($0,RSTART+1,RLENGTH-3); exit
 }
}')
if [[ -z "$temp" ]]; then
 for zone in /sys/class/thermal/thermal_zone*/temp; do
  [[ -r "$zone" ]] || continue
  raw=$(<"$zone")
  if [[ "$raw" =~ ^[0-9]+$ ]] && (( raw > 0 )); then
   temp=$(awk -v t="$raw" 'BEGIN {printf "%.1f",t/1000}')
   break
  fi
 done
fi
if [[ -z "$temp" ]]; then
 echo '{"text":"󰔏 n/a","tooltip":"Teplotu se nepodařilo zjistit"}'
 exit 0
fi
percent=$(awk -v t="$temp" 'BEGIN {if(t>100)t=100;if(t<0)t=0;printf "%d",t}')
graph=$(make_graph "$percent" "$HOME/.cache/waybar-temperature-history")
printf '{"text":"󰔏 %s°C","percentage":%s,"tooltip":"Teplota: %s°C\\n%s"}\n' "$temp" "$percent" "$temp" "$graph"

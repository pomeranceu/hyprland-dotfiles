#!/usr/bin/env bash
mkdir -p "$HOME/.cache"
uid="$(id -u)"

pkill -u "$uid" -x waybar 2>/dev/null || true

nohup waybar \
  -c "$HOME/.config/waybar/config.jsonc" \
  -s "$HOME/.config/waybar/style.css" \
  >> "$HOME/.cache/waybar.log" 2>&1 </dev/null &

if ! pgrep -u "$uid" -x hyprpaper >/dev/null 2>&1; then
    nohup hyprpaper \
      >> "$HOME/.cache/hyprpaper.log" 2>&1 </dev/null &
fi

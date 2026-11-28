#!/usr/bin/env bash
ws="${1:-}"
[[ "$ws" =~ ^([1-9]|10)$ ]] || exit 1
hyprctl dispatch "hl.dsp.focus({ workspace = \"$ws\" })"

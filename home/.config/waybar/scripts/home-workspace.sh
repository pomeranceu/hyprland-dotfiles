#!/usr/bin/env bash
current=$(hyprctl -j activeworkspace | python -c 'import json,sys; print(json.load(sys.stdin).get("id",""))')
if [[ "$current" == "11" ]]; then
    hyprctl eval 'hl.dispatch(hl.dsp.focus({ workspace = "previous" }))'
else
    hyprctl eval 'hl.dispatch(hl.dsp.focus({ workspace = 11 }))'
fi

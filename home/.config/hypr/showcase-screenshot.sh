#!/usr/bin/env bash
# Výběr části obrazovky (slurp) -> schránka. Na Home (ws 11) dočasně vypne
# „showcase“ režim: submapa catchall jinak pohltí kliky i Esc a kurzor je skrytý.

active="$(hyprctl -j activeworkspace 2>/dev/null |
    python -c 'import json,sys; print(json.load(sys.stdin).get("id",""))' 2>/dev/null)"

restore_home() {
    # zpět do showcase jen pokud jsme pořád na Home
    now="$(hyprctl -j activeworkspace 2>/dev/null |
        python -c 'import json,sys; print(json.load(sys.stdin).get("id",""))' 2>/dev/null)"
    [[ "$now" == "11" ]] || return 0
    hyprctl eval 'local p = hl.get_cursor_pos(); if p then hl.dispatch(hl.dsp.cursor.move({x=p.x,y=p.y+50})) end' >/dev/null 2>&1
    sleep 0.15
    hyprctl eval 'hl.config({ cursor = { inactive_timeout = 1 } }); hl.device({ name = "bcm5974", enabled = false }); hl.dispatch(hl.dsp.submap("showcase"))' >/dev/null 2>&1
}

if [[ "$active" == "11" ]]; then
    hyprctl eval 'hl.dispatch(hl.dsp.submap("reset")); hl.device({ name = "bcm5974", enabled = true }); hl.config({ cursor = { inactive_timeout = 0 } })' >/dev/null 2>&1
    trap restore_home EXIT
    sleep 0.15
fi

geometry="$(slurp)" || exit 0   # Esc / pravé tlačítko = zrušit

grim -g "$geometry" - | wl-copy
exit "${PIPESTATUS[0]}"

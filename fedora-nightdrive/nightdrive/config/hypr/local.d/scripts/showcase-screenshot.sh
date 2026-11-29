#!/usr/bin/env bash
# showcase-screenshot.sh [clip|winclip|fullclip]: screenshot do schránky. Na Home (ws 11) dočasně vypne
# „showcase“ režim: submapa catchall jinak pohltí kliky i Esc a kurzor je skrytý.

active="$(hyprctl -j activeworkspace 2>/dev/null |
    python3 -c 'import json,sys; print(json.load(sys.stdin).get("id",""))' 2>/dev/null)"

restore_home() {
    # zpět do showcase jen pokud jsme pořád na Home
    now="$(hyprctl -j activeworkspace 2>/dev/null |
        python3 -c 'import json,sys; print(json.load(sys.stdin).get("id",""))' 2>/dev/null)"
    [[ "$now" == "11" ]] || return 0
    hyprctl eval 'local p = hl.get_cursor_pos(); if p then hl.dispatch(hl.dsp.cursor.move({x=p.x,y=p.y+50})) end' >/dev/null 2>&1
    sleep 0.15
    hyprctl eval 'hl.config({ cursor = { inactive_timeout = 1 } }); hl.device({ name = "apple-spi-trackpad", enabled = false }); hl.dispatch(hl.dsp.submap("showcase"))' >/dev/null 2>&1
}

if [[ "$active" == "11" ]]; then
    hyprctl eval 'hl.dispatch(hl.dsp.submap("reset")); hl.device({ name = "apple-spi-trackpad", enabled = true }); hl.config({ cursor = { inactive_timeout = 0 } })' >/dev/null 2>&1
    trap restore_home EXIT
    sleep 0.15
fi

# Screenshot Nightdrive (zvuk, náhled v notifikaci): clip = výřez, winclip = okno, fullclip = celá obrazovka.
# Běží v popředí, aby se Home vrátil až po výběru (Esc / pravé tlačítko = zrušit).
"$HOME/.config/hypr/scripts/screenshot" "${1:-clip}"

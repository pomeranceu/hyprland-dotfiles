#!/usr/bin/env bash
# Výpis fastfetch v okně na domovské ploše (95-home.lua).
# Okno se otevře malé a Hyprland ho teprve pak zvětší pravidlem: výpis se proto kreslí až po ustálení velikosti
# a znovu při každé změně (SIGWINCH), jinak by začátek odjel nahoru. Dlouhé řádky se ořezávají, nezalamují do loga.
export TERM=xterm-kitty

stty -echo 2>/dev/null       # hyprtheme: odpovědi kitty grafiky se nevypíšou jako text
printf '\033[?25l\033[?7l'   # bez kurzoru, bez zalamování řádků

render() {
    printf '\033[H\033[2J\033[3J'   # smazat i historii, ať nic nezůstane nad výpisem
    printf '\n'
    fastfetch --config "$HOME/.config/fastfetch/showcase.jsonc"
}

pending=0
trap 'pending=1' WINCH
sleep 0.4    # okno dostane konečnou velikost
render
# Čekat bez buzení procesoru: jeden `sleep infinity`, `wait` ho přeruší až SIGWINCH (dřív se tu každých 0,3 s
# spouštěl nový sleep – ~3 procesy za vteřinu pořád, i když Home nebyla vidět)
sleep infinity & idle=$!
trap 'kill $idle 2>/dev/null' EXIT
while :; do
    wait $idle
    if (( pending )); then
        pending=0
        sleep 0.15   # počkat, až se velikost ustálí
        render
    fi
    kill -0 $idle 2>/dev/null || { sleep infinity & idle=$!; }
done

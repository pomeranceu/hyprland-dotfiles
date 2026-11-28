#!/usr/bin/env bash

ART_DIR="$HOME/Downloads/img asci/ascii"
STATE_DIR="$HOME/.local/state/terminal-ascii"
LAST_FILE="$STATE_DIR/last.txt"

mkdir -p "$STATE_DIR"
shopt -s nullglob
files=("$ART_DIR"/*.txt)

if (( ${#files[@]} == 0 )); then
    printf 'Nenalezeny TXT soubory v: %s\n' "$ART_DIR"
    exec sleep infinity
fi

last=""
[[ -f "$LAST_FILE" ]] && last=$(<"$LAST_FILE")

choices=()
for file in "${files[@]}"; do
    [[ "$file" != "$last" ]] && choices+=("$file")
done

((${#choices[@]})) || choices=("${files[@]}")

selected="${choices[RANDOM % ${#choices[@]}]}"
printf '%s\n' "$selected" > "$LAST_FILE"

clear
printf '\033[?25l'
cat -- "$selected"
exec sleep infinity

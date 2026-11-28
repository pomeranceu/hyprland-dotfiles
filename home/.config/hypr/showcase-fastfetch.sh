#!/usr/bin/env bash
export TERM=xterm-kitty

stty -echo 2>/dev/null   # hyprtheme: odpovědi kitty grafiky se nevypíšou jako text
clear
printf '\n\n\n'
fastfetch --config "$HOME/.config/fastfetch/showcase.jsonc"
printf '\n'
printf '\033[?25l'
exec sleep infinity

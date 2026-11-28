#!/usr/bin/env bash

choice=$(printf '%s\n' \
    'Vypnout počítač' \
    'Restartovat' \
    'Odhlásit se' \
    'Uspat počítač' \
    'Zrušit' |
    wofi --dmenu --prompt 'Napájení' --insensitive) || exit 0

case "$choice" in
    'Vypnout počítač')
        systemctl poweroff
        ;;
    'Restartovat')
        systemctl reboot
        ;;
    'Odhlásit se')
        hyprctl dispatch 'hl.dsp.exit()'
        ;;
    'Us pat počítač'|'Uspat počítač')
        systemctl suspend
        ;;
    *)
        exit 0
        ;;
esac

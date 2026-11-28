#!/usr/bin/env bash

notify() {
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "Wi-Fi" "$1" 2>/dev/null || true
    fi
}

nmcli radio wifi on >/dev/null 2>&1

networks=$(nmcli -g SSID device wifi list --rescan yes 2>/dev/null |
    sed 's/\\:/:/g' |
    sed '/^[[:space:]]*$/d' |
    sort -u)

if [[ -z "$networks" ]]; then
    notify "Nebyly nalezeny žádné Wi-Fi sítě."
    exit 1
fi

chosen=$(printf '%s\n' "$networks" |
    wofi --dmenu --prompt "Vyber Wi-Fi") || exit 0
[[ -z "$chosen" ]] && exit 0

if nmcli -g NAME connection show | grep -Fxq -- "$chosen"; then
    if nmcli --wait 15 connection up id "$chosen" >/dev/null 2>&1; then
        notify "Připojeno k síti $chosen."
        exit 0
    fi
fi

if result=$(nmcli --wait 12 device wifi connect "$chosen" 2>&1); then
    notify "Připojeno k síti $chosen."
    exit 0
fi

password=$(wofi --dmenu --password --prompt "Heslo pro $chosen") || exit 0
[[ -z "$password" ]] && exit 0

if result=$(nmcli --wait 20 device wifi connect "$chosen" password "$password" 2>&1); then
    notify "Připojeno k síti $chosen."
else
    notify "Připojení se nezdařilo: $result"
fi

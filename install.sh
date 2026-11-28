#!/usr/bin/env bash
# Instalace Hyprland prostředí (hyprtheme) na Arch Linux.
#   ./install.sh            balíčky + konfigurace
#   ./install.sh --no-pkgs  jen konfigurace (balíčky už máš)
set -euo pipefail
cd "$(dirname "$0")"
REPO=$PWD
ORIG_HOME=/home/pomeranc   # cesta, pod kterou byla konfigurace vytvořena

PKGS=(
    hyprland hyprpaper xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    waybar kitty fastfetch wofi cava btop dolphin
    pipewire pipewire-pulse wireplumber pavucontrol playerctl brightnessctl
    networkmanager blueman lm_sensors libnotify grim slurp wl-clipboard
    python python-gobject python-cairo gtk3 gtk-layer-shell imagemagick jq curl
    ttf-fantasque-nerd ttf-jetbrains-mono-nerd
    # hyprpm potřebuje k sestavení pluginu hyprexpo:
    git cmake meson cpio pkgconf gcc
)
AUR_PKGS=(oh-my-posh-bin librewolf-bin)

if [[ "${1:-}" != "--no-pkgs" ]]; then
    command -v pacman >/dev/null || { echo "Skript je pro Arch Linux (pacman)."; exit 1; }
    echo "==> Instaluji balíčky (pacman)"
    sudo pacman -S --needed "${PKGS[@]}"
    if command -v yay >/dev/null; then
        echo "==> Instaluji balíčky z AUR (yay)"
        yay -S --needed "${AUR_PKGS[@]}"
    else
        echo "!!  yay chybí – z AUR doinstaluj ručně: ${AUR_PKGS[*]}"
    fi
fi

echo "==> Zálohuji soubory, které se přepíšou"
BACKUP="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
(cd home && find . -type f) | while IFS= read -r f; do
    if [[ -e "$HOME/$f" ]]; then
        mkdir -p "$BACKUP/$(dirname "$f")"
        cp -a "$HOME/$f" "$BACKUP/$f"
    fi
done
[[ -d "$BACKUP" ]] && echo "    záloha: $BACKUP" || echo "    nic k zálohování"

echo "==> Kopíruji konfiguraci do $HOME"
(cd home && tar -cf - .) | (cd "$HOME" && tar -xf -)

if [[ "$HOME" != "$ORIG_HOME" ]]; then
    echo "==> Přepisuji cesty $ORIG_HOME → $HOME"
    (cd home && find . -type f) | while IFS= read -r f; do
        if grep -qIF "$ORIG_HOME" "$HOME/$f" 2>/dev/null; then
            sed -i "s|$ORIG_HOME|$HOME|g" "$HOME/$f"
        fi
    done
fi

echo "==> Příkazy theme-*"
mkdir -p "$HOME/.local/bin"
for cmd in "$HOME"/.local/share/hyprtheme/bin/theme-*; do
    ln -sf "$cmd" "$HOME/.local/bin/$(basename "$cmd")"
done
chmod +x "$HOME"/.local/bin/* "$HOME"/.local/share/hyprtheme/bin/* \
    "$HOME"/.config/hypr/*.sh "$HOME"/.config/waybar/scripts/* 2>/dev/null || true

echo "==> ~/.bashrc (prompt + uvítací fastfetch)"
touch "$HOME/.bashrc"
if ! grep -q "BEGIN HYPRTHEME prompt" "$HOME/.bashrc"; then
    printf '\n' >> "$HOME/.bashrc"
    cat "$REPO/bashrc.hyprtheme" >> "$HOME/.bashrc"
fi
grep -q '\.local/bin' "$HOME/.bashrc" || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"

systemctl --user daemon-reload 2>/dev/null || true

if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    echo "==> Plugin hyprexpo (přehled ploch)"
    hyprpm update && hyprpm add https://github.com/sandwichfarm/hyprexpo && hyprpm enable hyprexpo || \
        echo "!!  hyprexpo se nepodařilo nainstalovat – zkus později: hyprpm update; hyprpm add https://github.com/sandwichfarm/hyprexpo; hyprpm enable hyprexpo"
    echo "==> Aplikuji téma"
    "$HOME/.local/bin/theme-apply" "$(cat "$HOME/.config/hyprtheme/current-profile" 2>/dev/null || echo sakura)" || true
else
    cat <<EOF

Hotovo. Další kroky:
  1. Přihlas se do Hyprlandu.
  2. V terminálu (Super+Q / kitty) spusť:
       hyprpm update && hyprpm add https://github.com/sandwichfarm/hyprexpo && hyprpm enable hyprexpo
       theme-apply nature        # nebo jiný profil, seznam: theme
EOF
fi
echo "Hotovo."

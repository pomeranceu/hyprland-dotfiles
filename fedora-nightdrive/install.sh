#!/bin/bash
# Moje prostředí na Fedora Asahi Remix nad Nightdrive (https://nightdrive.sh): hyprtheme, domovská plocha, zkratky
# z Archu, lišta, Riff (Spotify) a pár úprav zvuku. Spouští se až na hotové instalaci Nightdrive (~/dotfiles).
#   ./install.sh            všechno
#   ./install.sh --no-pkgs  bez flatpaku Riff
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")
nd=$HOME/dotfiles
ORIG_HOME=/home/oni-chan   # cesta, pod kterou byla konfigurace vytvořena
pkgs=1; [[ ${1:-} == --no-pkgs ]] && pkgs=0

[[ -d $nd/.git && -x $nd/bin/nightdrive ]] || { echo "Chybí Nightdrive v $nd: nejdřív ho nainstaluj." >&2; exit 1; }

BACKUP="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
backup() { [[ -e $1 ]] || return 0; mkdir -p "$BACKUP/$(dirname "${1#"$HOME"/}")"; cp -a "$1" "$BACKUP/${1#"$HOME"/}"; }
put() {   # put ZDROJ CÍL: zkopíruje soubor, přepíše cesty na tvého uživatele
  backup "$2"; mkdir -p "$(dirname "$2")"; cp -a "$1" "$2"
  grep -qIF -e "$ORIG_HOME" -e "@HOME@" "$2" 2>/dev/null && sed -i -e "s|$ORIG_HOME|$HOME|g" -e "s|@HOME@|$HOME|g" "$2"
  return 0
}

echo "==> Konfigurace do $HOME (záloha přepsaných: $BACKUP)"
(cd "$here/home" && find . -type f) | while IFS= read -r f; do
  f=${f#./}
  # rozsah hlasitosti reproduktorů jen na MacBooku Pro 14" M1 Pro/Max (J314)
  if [[ $f == .config/wireplumber/* || $f == .config/asahi-audio/* ]] && ! grep -qs AppleJ314 /proc/asound/cards; then continue; fi
  put "$here/home/$f" "$HOME/$f"
done

echo "==> Tapety do ~/Pictures/Wallpapers"
mkdir -p "$HOME/Pictures/Wallpapers"
cp -an "$repo/home/Desktop/Pictures/Wallpaper/." "$HOME/Pictures/Wallpapers/"

echo "==> Vrstva nad Nightdrive (git-ignorované local soubory v $nd)"
(cd "$here/nightdrive/config" && find . -type f) | while IFS= read -r f; do put "$here/nightdrive/config/${f#./}" "$nd/config/${f#./}"; done
# Domovská plocha se přejmenovala (načítá se po 90-monitors.lua): starý soubor by ji definoval podruhé
old_home=$nd/config/hypr/local.d/40-home.lua
[[ -e $old_home ]] && { backup "$old_home"; rm -f "$old_home"; }

echo "==> Úpravy souborů Nightdrive (nightdrive-changes.patch)"
if git -C "$nd" apply --check "$here/nightdrive/nightdrive-changes.patch" 2>/dev/null; then
  git -C "$nd" apply "$here/nightdrive/nightdrive-changes.patch" && echo "    použito"
elif git -C "$nd" apply --reverse --check "$here/nightdrive/nightdrive-changes.patch" 2>/dev/null; then
  echo "    už jsou použité"
else
  echo "    nejde použít čistě (Nightdrive se mezitím změnil): git -C $nd apply --3way $here/nightdrive/nightdrive-changes.patch" >&2
fi

echo "==> Příkazy theme-*"
mkdir -p "$HOME/.local/bin"
for cmd in "$HOME"/.local/share/hyprtheme/bin/theme-*; do ln -sf "$cmd" "$HOME/.local/bin/$(basename "$cmd")"; done
chmod +x "$HOME"/.local/share/hyprtheme/bin/* "$nd"/config/hypr/local.d/scripts/* "$HOME"/.local/share/nightdrive/plugins/riff/status

if (( pkgs )); then
  echo "==> Riff (Spotify, Flathub)"
  flatpak install --user -y --noninteractive flathub dev.diegovsky.Riff || echo "    Riff se nenainstaloval" >&2
fi
"$nd/bin/nightdrive" plugins installed >/dev/null 2>&1 || true

echo "==> Načtení"
systemctl --user restart xdg-desktop-portal.service 2>/dev/null || true
grep -qs AppleJ314 /proc/asound/cards && systemctl --user restart wireplumber.service 2>/dev/null || true
[[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] && hyprctl reload >/dev/null || true
echo "Hotovo. Profil přepneš příkazem theme-apply <profil> (seznam: theme)."

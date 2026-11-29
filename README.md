# Hyprland dotfiles · hyprtheme

Moje Hyprland prostředí pro Arch Linux. Je postavené na **hyprtheme**, sadě designových profilů. Jedním příkazem se přepne všechno najednou: tapeta, barevná paleta odvozená z tapety, Hyprland, Waybar, widgety na ploše, Kitty, prompt (oh-my-posh), fastfetch, wofi a GTK akcenty.

> **Fedora Asahi Remix (MacBook):** stejné prostředí nad Nightdrive je ve složce [`fedora-nightdrive/`](fedora-nightdrive/README.md).

## Instalace

```bash
git clone https://github.com/pomeranceu/hyprland-dotfiles.git
cd hyprland-dotfiles
./install.sh
```

`install.sh` udělá tohle:
1. Nainstaluje balíčky přes `pacman`, z AUR přes `yay` doinstaluje `oh-my-posh-bin` a `librewolf-bin`. Bez balíčků spusť `./install.sh --no-pkgs`.
2. Všechny soubory, které by přepsal, zazálohuje do `~/.dotfiles-backup-<datum>/`.
3. Zkopíruje konfiguraci do domovské složky a přepíše cesty na tvého uživatele.
4. Vytvoří příkazy `theme-*` a do `~/.bashrc` přidá prompt a uvítací fastfetch.

Po prvním přihlášení do Hyprlandu spusť:

```bash
hyprpm update && hyprpm add https://github.com/sandwichfarm/hyprexpo && hyprpm enable hyprexpo
theme-apply nature
```

`theme-apply` nastaví tapetu i na monitory, které máš skutečně připojené.

## Profily

Příkaz `theme` vypíše všechny profily. Profil přepneš tak, že napíšeš jeho jméno:

`admin` `crimson` `foxy` `hack` `lofi` `love` `midnight` `mono` `nature` `neon` `planetar` `sakura` `sunset` `violet`

| Příkaz | Co dělá |
|---|---|
| `theme` | Seznam profilů |
| `theme-apply <profil>` | Přepnutí profilu (`--wallpaper OBRÁZEK` použije vlastní tapetu) |
| `theme-menu` | Výběr profilu z menu |
| `theme-wall --pick` | Výběr tapety |
| `theme-backup` / `theme-restore` | Záloha a obnova konfigurace |
| `ascii [neko\|waifu\|kitsune]` | Náhodný anime obrázek jako barevné ASCII (nekos.best) |

## Zkratky (Super = klávesa Windows)

| Klávesa | Akce |
|---|---|
| Super+Q | Terminál (kitty) |
| Super+Space | Spouštěč aplikací (wofi) |
| Super+E | Soubory (dolphin) |
| Super+C | Zavřít okno |
| Super+1…0 | Plochy |
| Super+S | Odkládací plocha |
| Mediální klávesy | Hlasitost, jas, hudba (playerctl) |

## Obsah

```
home/.config/hypr          hyprland.lua (Lua konfigurace, Hyprland 0.57+), hyprtheme.lua, hyprpaper
home/.config/waybar        lišta a skripty (hudba, CPU, wifi, power menu…)
home/.config/kitty, fastfetch, wofi, cava, oh-my-posh, gtk-3.0, gtk-4.0
home/.local/share/hyprtheme  engine témat: profily, šablony, widgety, loga
home/.local/bin            theme, příkazy profilů, ascii
home/Desktop/Pictures/Wallpaper  tapety, které profily používají
```

## Poznámky

- Potřebuješ **Hyprland 0.57+**, konfigurace je v Lua.
- Klávesy podsvícení klávesnice jsou nastavené pro MacBook (`smc::kbd_backlight`). Na jiném hardwaru nic nedělají.
- Tapety jsou z internetu a práva k nim patří jejich autorům.

# Fedora Asahi Remix · Nightdrive

Moje prostředí z Archu přenesené na MacBook Pro 14" (M1 Pro) s Fedora Asahi Remix. Běží jako vrstva nad
[Nightdrive](https://nightdrive.sh): Nightdrive řídí sezení (přihlášení, lištu v Quickshellu, notifikace, launcher)
a tady je vzhled, chování a domovská plocha z Archu.

## Instalace

Nejdřív nainstaluj Nightdrive (`~/dotfiles`), potom:

```bash
git clone https://github.com/pomeranceu/hyprland-dotfiles.git
cd hyprland-dotfiles/fedora-nightdrive
./install.sh            # --no-pkgs: bez flatpaku Riff
theme-apply lofi
```

Skript zazálohuje každý soubor, který přepisuje, do `~/.dotfiles-backup-<datum>/` a přepíše cesty na tvého uživatele.

## Co tu je

| Cesta | Co dělá |
|---|---|
| `nightdrive/config/hypr/local.d/` | Vrstva nad Hyprlandem Nightdrive (git-ignorovaná místa v `~/dotfiles`) |
| ↳ `10-arch.lua` | Vzhled a animace z Archu |
| ↳ `20-keys.lua` | Zkratky z Archu, plochy na fyzických klávesách (česká klávesnice), hlasitost |
| ↳ `30-hyprtheme.lua` | Napojení hyprtheme (barvy, okraje, blur podle profilu) |
| ↳ `90-monitors.lua`, `scripts/ws-go` | Dva displeje jako jedna sada ploch: ⌘1–⌘0 na displeji s fokusem, stejná plocha na obou = sdílený terminál (tmux) nebo zrcadlení; ⌘\` / ⌘⌃↑↓ druhý displej |
| ↳ `95-home.lua` | Domovská plocha (⌘H), načítá se po `90-monitors.lua`: fastfetch a matrix, skrytý kurzor, vypnutý trackpad; screenshoty (⌘⇧S, ⌘⌥S, ⌘⌥⇧S) na chvíli zapnou myš |
| ↳ `50-power.lua` | Na baterii 60 Hz, na nabíječce 120 Hz |
| ↳ `60-watchers.lua` | Hlídače: indikátor mikrofonu/kamery podle PipeWire (`privacy-watch`), na baterii vypne Bluetooth po 10 min bez zařízení (`bt-idle-off`) |
| ↳ `scripts/volume` | Hlasitost klávesami: do 10 % po 1 %, výš po 5 %; neodtlumuje zbytečně (to na Asahi srazilo hudbu o ~12 dB) |
| `nightdrive/config/quickshell/local/`, `nightdrive/config/topbar/` | Budíky CPU, RAM a teploty v liště s menu |
| `nightdrive/nightdrive-changes.patch` | Úpravy přímo v souborech Nightdrive (viz níže); základ: `nightdrive-base-commit` |
| `home/.local/share/hyprtheme/` | hyprtheme upravený pro Fedoru a Nightdrive (lišta Quickshell místo Waybaru) |
| `home/.local/share/nightdrive/plugins/riff/` | Ikona not v liště pro Riff: levé tlačítko otevře Riff, pravé play/pauza |
| `home/.config/xdg-desktop-portal/` | Secret portál přes gnome-keyring: flatpaky (Riff) si pamatují přihlášení |
| `home/.config/wireplumber/`, `home/.config/asahi-audio/` | Reproduktory J314: rozsah hlasitosti −60 až +3 dB místo −42,5 až 0 dB (jen na J314) |
| `home/.config/fastfetch/` | Výpis v terminálu (s ikonami) a na domovské ploše |
| `nightdrive/config/kitty/local.conf`, `home/.config/tmux/` | Každý terminál kitty běží v neviditelném tmuxu (sdílení na dvou displejích) |
| `home/.local/bin/shortcut` | Příkaz `shortcut`: přehled všeho, co je tu navíc nad Nightdrive (zkratky, příkazy, automatiky) s nadpisy |
| `home/.local/share/hyprtheme/bin/ff-greet` | Uvítací fastfetch: v tmuxu kreslí obrázek profilu přes Unicode placeholdery kitty, textová loga beze změny |
| `home/.config/hyprtheme/` | Aktuální profil, paleta a nastavení hyprtheme (záloha stavu) |
| `kernel-fairydust/` | Experimentální jádro s obrazem přes USB-C: konfigurace, instalace, návrat ([README](kernel-fairydust/README.md)) |
| `tools/realesrgan-ncnn-vulkan-fedora.patch` | Úprava [Real-ESRGAN-ncnn-vulkan](https://github.com/xinntao/Real-ESRGAN-ncnn-vulkan) pro sestavení se systémovým ncnn na Fedoře (AI zvětšování fotek) |

### Úpravy v Nightdrive (`nightdrive-changes.patch`)

- Lišta: ostrůvky jako ve Waybaru, barevné okénko ploch jede za myší (pružně se protáhne), měkký stín místo zdvojeného rámečku
- Moduly lišty umí levým tlačítkem spustit příkaz (klíč `left`)
- Menu Display: posuvník podsvícení klávesnice
- F8 bez přehrávače spustí Riff, Riff v seznamu aplikací (místo Decku)

Nightdrive s necommitnutými změnami `nightdrive update` přeskakuje. Před updatem změny odlož
(`git -C ~/dotfiles stash`), po něm je vrať (`git -C ~/dotfiles stash pop`) a případné konflikty vyřeš.

## Spotify

Spotify nemá aplikaci pro ARM, proto [Riff](https://flathub.org/apps/dev.diegovsky.Riff) (neoficiální klient, potřebuje
Premium). Deck z Nightdrive je odebraný: `nightdrive apps` ho vede jako nenainstalovaný a update ho nevrátí.

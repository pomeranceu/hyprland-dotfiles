# hyprtheme – společné funkce pro theme-* příkazy
# shellcheck shell=bash

HT_ROOT="$HOME/.local/share/hyprtheme"
HT_BACKUPS="$HOME/.local/share/hyprland-theme-backups"
HT_STATE="$HOME/.config/hyprtheme"          # stav (aktivní profil, vygenerované barvy)
HT_PROFILES="$HT_ROOT/profiles"
HT_TRASH="$HT_BACKUPS/.trash"

# Cesty (relativně k $HOME), které systém spravuje, zálohuje a obnovuje.
# Záměrně NEobsahuje: cache, dokumenty, klíče, hesla, prohlížeče, samotný nástroj hyprtheme.
HT_MANAGED_PATHS=(
    # Nightdrive verze: jen soubory hyprtheme. ~/.config/hypr, kitty a gtk patří Nightdrive (git repo ~/dotfiles),
    # obnova by je přepsala – tvoje vrstva je v ~/.config/hypr/local.d.
    ".config/hypr/local.d"
    ".config/kitty/local.conf"
    ".config/fastfetch"
    ".config/oh-my-posh"
    ".config/wofi"
    ".bashrc"
    ".config/hyprtheme"
)

c_reset=$'\e[0m'; c_dim=$'\e[2m'; c_bold=$'\e[1m'
c_acc=$'\e[38;2;245;169;206m'; c_ok=$'\e[38;2;166;227;161m'; c_err=$'\e[38;2;243;139;168m'; c_info=$'\e[38;2;137;180;250m'

ht_say()  { printf '%s✿%s %s\n' "$c_acc" "$c_reset" "$*"; }
ht_ok()   { printf '%s✔%s %s\n' "$c_ok" "$c_reset" "$*"; }
ht_warn() { printf '%s!%s %s\n' "$c_err" "$c_reset" "$*" >&2; }
ht_die()  { printf '%s✘ %s%s\n' "$c_err" "$*" "$c_reset" >&2; exit 1; }

ht_current_wallpaper() {
    local w=""
    if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        w=$("$HOME/.config/hypr/scripts/wallpaper" current 2>/dev/null)
    fi
    if [[ -z "$w" || ! -f "$w" ]]; then
        w=$(cat "$HT_STATE/current-wallpaper" 2>/dev/null)
    fi
    printf '%s' "$w"
}

ht_current_profile() {
    [[ -f "$HT_STATE/current-profile" ]] && cat "$HT_STATE/current-profile" || echo "(žádný – původní konfigurace)"
}

# Vytvoří zálohu. $1 = štítek (nepovinný). Vypíše cestu k záloze na stdout (poslední řádek).
ht_make_backup() {
    local label="${1:-manual}" ts dir rel present=() absent=()
    label=$(printf '%s' "$label" | tr -c 'A-Za-z0-9_-' '-' | sed 's/-*$//')
    ts=$(date +%Y-%m-%d_%H-%M-%S)
    dir="$HT_BACKUPS/${ts}_${label}"
    local n=1
    while [[ -e "$dir" ]]; do dir="$HT_BACKUPS/${ts}_${label}-$n"; ((n++)); done   # nikdy nepřepisovat
    mkdir -p "$dir"

    for rel in "${HT_MANAGED_PATHS[@]}"; do
        if [[ -e "$HOME/$rel" || -L "$HOME/$rel" ]]; then present+=("$rel"); else absent+=("$rel"); fi
    done
    printf '%s\n' "${present[@]}" > "$dir/paths.present"
    printf '%s\n' "${absent[@]}"  > "$dir/paths.absent"

    if ((${#present[@]})); then
        tar -C "$HOME" --acls --xattrs -czf "$dir/files.tar.gz" -- "${present[@]}" \
            || { rm -rf "$dir"; ht_die "Vytvoření archivu selhalo – záloha zrušena."; }
        tar -tzf "$dir/files.tar.gz" >/dev/null || { rm -rf "$dir"; ht_die "Archiv je poškozený – záloha zrušena."; }
    fi

    local wp; wp=$(ht_current_wallpaper)
    if [[ -n "$wp" && -f "$wp" ]]; then
        mkdir -p "$dir/wallpaper"
        cp -a -- "$wp" "$dir/wallpaper/"
    fi

    {
        echo "DATE=$(date -Iseconds)"
        echo "LABEL=$label"
        echo "PROFILE=$(ht_current_profile)"
        echo "WALLPAPER=$wp"
        echo "HYPRLAND=$(hyprctl version 2>/dev/null | head -1)"
        echo "KERNEL=$(uname -r)"
    } > "$dir/meta.env"
    ( cd "$dir" && find . -type f ! -name SHA256SUMS -print0 | xargs -0 sha256sum > SHA256SUMS )
    chmod -R go-rwx "$dir"

    # Úplně první záloha = originál. Odkaz ORIGINAL se nikdy nemění.
    [[ -e "$HT_BACKUPS/ORIGINAL" ]] || ln -s "$(basename "$dir")" "$HT_BACKUPS/ORIGINAL"
    printf '%s\n' "$dir"
}

# Seznam záloh (nejnovější poslední), jen adresáře s meta.env
ht_backup_dirs() {
    local d
    for d in "$HT_BACKUPS"/*/; do
        d=${d%/}
        [[ -L "$d" ]] && continue
        [[ -f "$d/meta.env" ]] && printf '%s\n' "$d"
    done | sort
}

ht_meta() { grep -E "^$2=" "$1/meta.env" 2>/dev/null | head -1 | cut -d= -f2-; }

# Restart / reload všech částí desktopu podle aktuálních souborů na disku
ht_reload_desktop() {
    [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] || { ht_warn "Hyprland neběží – reload přeskočen."; return 0; }
    systemctl --user daemon-reload 2>/dev/null || true

    # Widgety: zastavit vždy; pokud je aktivní hyprtheme, znovu je spustí hyprland config (hyprtheme.lua)
    pkill -f "hyprtheme/widgets/desktop-widgets.py" 2>/dev/null || true

    timeout 8 hyprctl reload >/dev/null 2>&1 || ht_warn "Hyprland neodpověděl na reload."
    sleep 0.5
    local errs; errs=$(timeout 4 hyprctl configerrors 2>/dev/null | grep -v '^$' || true)
    [[ -n "$errs" ]] && ht_warn "Hyprland hlásí chyby konfigurace:"$'\n'"$errs"

    # Lišta, menu a notifikace Nightdrive: barvy profilu
    "$HT_ROOT/bin/theme-nightdrive-sync" 2>/dev/null || true

    # Tapeta (swaybg přes Nightdrive)
    local wp; wp=$(cat "$HT_STATE/current-wallpaper" 2>/dev/null)
    if [[ -n "$wp" && -f "$wp" ]]; then
        ht_set_wallpaper_live "$wp"
    fi

    # Kitty – načte znovu kitty.conf ve všech oknech
    pkill -USR1 -x kitty 2>/dev/null || true

    # Widgety jen tehdy, když obnovený stav používá hyprtheme
    if [[ -f "$HT_STATE/current-profile" && -f "$HT_STATE/hyprtheme.lua" ]] && ht_widgets_ok; then
        mkdir -p "$HOME/.cache/hyprtheme"
        setsid -f flock -n "$XDG_RUNTIME_DIR/hyprtheme-widgets.lock" python3 "$HT_ROOT/widgets/desktop-widgets.py" >>"$HOME/.cache/hyprtheme/widgets.log" 2>&1 </dev/null
    fi
    # Home terminály se znovu vytvoří podle obnovené konfigurace
    pkill -f -- '--class=home-fastfetch' 2>/dev/null || true
}

ht_set_wallpaper_live() {
    # Nightdrive: swaybg + zapamatovaná volba (launcher › Settings › Background ji ukazuje taky)
    "$HOME/.config/hypr/scripts/wallpaper" set "$1" >/dev/null 2>&1 || true
}

# Widgety na ploše potřebují GTK3 layer-shell (balíček gtk-layer-shell); bez něj se nespouštějí
ht_widgets_ok() { python3 -c 'import gi; gi.require_version("GtkLayerShell", "0.1")' 2>/dev/null; }

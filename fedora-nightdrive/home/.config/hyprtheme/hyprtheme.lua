-- ╭──────────────────────────────────────────────────────────────╮
-- │  hyprtheme · profil violet
-- │  VYGENEROVÁNO příkazem theme-apply – needitovat ručně.       │
-- │  Upravuj ~/.local/share/hyprtheme/profiles/<profil>/          │
-- ╰──────────────────────────────────────────────────────────────╯
HYPRTHEME = {
    profile     = "violet",
    home_matrix = false,
    matrix_color = "cyan",
    -- okna Home (podíl obrazovky): 40-home.lua je podle toho umístí při otevření; pravidlo se stejným jménem
    -- Hyprland po změně profilu nepřepíše
    home_ff = { x = 0.03, y = 0.35, w = 0.47, h = 0.60 },
    home_mx = { x = 0.70, y = 0.60, w = 0.27, h = 0.33 },
}

------------------------------------------------------------------ vzhled ----
hl.config({
    general = {
        gaps_in     = 4,
        gaps_out    = 10,
        border_size = 2,
        col = {
            active_border   = { colors = { "rgba(c9adfded)", "rgba(df98d9ed)", "rgba(98c4fded)" }, angle = 60 },
            inactive_border = "rgba(49455687)",
        },
    },
    decoration = {
        rounding         = 10,
        rounding_power   = 2.4,
        active_opacity   = 0.96,
        inactive_opacity = 0.88,
        dim_inactive     = false,
        shadow = {
            enabled      = true,
            range        = 16,
            render_power = 3,
            color        = 0xab0e0918,
        },
        blur = {
            enabled           = true,
            size              = 7,
            passes            = 2,
            noise             = 0.015,
            contrast          = 0.95,
            brightness        = 0.85,
            vibrancy          = 0.17,
            popups            = true,
            new_optimizations = true,
            xray              = false,
        },
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        background_color        = 0xff14101f,
    },
})

-- Animace: Nightdrive (posun ploch, šuplík) + okna z Archu – ~/.config/hypr/local.d/10-arch.lua

--------------------------------------------------------- vrstvy (blur) ----
hl.layer_rule({ name = "ht-widgets", match = { namespace = "^hyprtheme-.*" }, blur = true, ignore_alpha = 0.18 })
hl.layer_rule({ name = "ht-wofi",    match = { namespace = "^wofi$" },        blur = true, ignore_alpha = 0.25 })

----------------------------------------------------------------- okna ----
-- Kitty si průhlednost řídí samo (ostrý text, průhledné jen pozadí).
hl.window_rule({ name = "ht-kitty-opaque", match = { class = "^(kitty|home-fastfetch|home-matrix|ascii-portrait)$" }, opacity = "1.0 override 1.0 override" })
-- Dialogy a pomocná okna plovoucí a vycentrovaná
hl.window_rule({ name = "ht-float-tools", match = { class = "^(pavucontrol|org.pulseaudio.pavucontrol|blueman-manager|nm-connection-editor|zenity)$" },
                 float = true, size = { "monitor_w*0.42", "monitor_h*0.55" } })

-- Domovská plocha (ws 11): rozvržení podle profilu, barvy podle tapety
hl.window_rule({
    name = "ht-home-fastfetch", match = { class = "^home-fastfetch$" },
    size = { "monitor_w*0.47", "monitor_h*0.60" },
    move = { "monitor_w*0.03", "monitor_h*0.35" },
    rounding = 10 + 4, border_size = 1,
    border_color = "rgba(c9adfd99) rgba(df98d966) 45deg",
})
hl.window_rule({
    name = "ht-home-matrix", match = { class = "^home-matrix$" },
    size = { "monitor_w*0.27", "monitor_h*0.33" },
    move = { "monitor_w*0.70", "monitor_h*0.60" },
    rounding = 10 + 4, border_size = 1,
    border_color = "rgba(df98d987) rgba(c9adfd54) 45deg",
})

-- Zkratky (⌘⇧T, ⌘⇧W) a start widgetů: ~/.config/hypr/local.d/20-keys.lua a 30-hyprtheme.lua

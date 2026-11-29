-- ╭──────────────────────────────────────────────────────────────╮
-- │  hyprtheme · profil {{$NAME}}
-- │  VYGENEROVÁNO příkazem theme-apply – needitovat ručně.       │
-- │  Upravuj ~/.local/share/hyprtheme/profiles/<profil>/          │
-- ╰──────────────────────────────────────────────────────────────╯
HYPRTHEME = {
    profile     = "{{$NAME}}",
    home_matrix = {{$HOME_MATRIX_LUA}},
    matrix_color = "{{$MATRIX_COLOR}}",
    -- okna Home (podíl obrazovky): 40-home.lua je podle toho umístí při otevření; pravidlo se stejným jménem
    -- Hyprland po změně profilu nepřepíše
    home_ff = { x = {{$HOME_FF_X}}, y = {{$HOME_FF_Y}}, w = {{$HOME_FF_W}}, h = {{$HOME_FF_H}} },
    home_mx = { x = {{$HOME_MX_X}}, y = {{$HOME_MX_Y}}, w = {{$HOME_MX_W}}, h = {{$HOME_MX_H}} },
}

------------------------------------------------------------------ vzhled ----
hl.config({
    general = {
        gaps_in     = {{$GAPS_IN}},
        gaps_out    = {{$GAPS_OUT}},
        border_size = {{$BORDER}},
        col = {
            active_border   = { colors = { "{{accent:hypr:0.93}}", "{{accent2:hypr:0.93}}", "{{accent3:hypr:0.93}}" }, angle = {{$BORDER_ANGLE}} },
            inactive_border = "{{overlay:hypr:0.53}}",
        },
    },
    decoration = {
        rounding         = {{$ROUNDING}},
        rounding_power   = 2.4,
        active_opacity   = {{$OPACITY_ACTIVE}},
        inactive_opacity = {{$OPACITY_INACTIVE}},
        dim_inactive     = false,
        shadow = {
            enabled      = true,
            range        = {{$SHADOW_RANGE}},
            render_power = 3,
            color        = {{bg_alt:argb:0.67}},
        },
        blur = {
            enabled           = true,
            size              = {{$BLUR_SIZE}},
            passes            = {{$BLUR_PASSES}},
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
        background_color        = {{bg:argb:1}},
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
    size = { "monitor_w*{{$HOME_FF_W}}", "monitor_h*{{$HOME_FF_H}}" },
    move = { "monitor_w*{{$HOME_FF_X}}", "monitor_h*{{$HOME_FF_Y}}" },
    rounding = {{$ROUNDING}} + 4, border_size = 1,
    border_color = "{{accent:hypr:0.6}} {{accent2:hypr:0.4}} 45deg",
})
hl.window_rule({
    name = "ht-home-matrix", match = { class = "^home-matrix$" },
    size = { "monitor_w*{{$HOME_MX_W}}", "monitor_h*{{$HOME_MX_H}}" },
    move = { "monitor_w*{{$HOME_MX_X}}", "monitor_h*{{$HOME_MX_Y}}" },
    rounding = {{$ROUNDING}} + 4, border_size = 1,
    border_color = "{{accent2:hypr:0.53}} {{accent:hypr:0.33}} 45deg",
})

-- Zkratky (⌘⇧T, ⌘⇧W) a start widgetů: ~/.config/hypr/local.d/20-keys.lua a 30-hyprtheme.lua

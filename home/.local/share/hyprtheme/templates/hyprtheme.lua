-- ╭──────────────────────────────────────────────────────────────╮
-- │  hyprtheme · profil {{$NAME}}
-- │  VYGENEROVÁNO příkazem theme-apply – needitovat ručně.       │
-- │  Upravuj ~/.local/share/hyprtheme/profiles/<profil>/          │
-- ╰──────────────────────────────────────────────────────────────╯
HYPRTHEME = {
    profile     = "{{$NAME}}",
    home_matrix = {{$HOME_MATRIX_LUA}},
    matrix_color = "{{$MATRIX_COLOR}}",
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

-------------------------------------------------------------- animace ----
-- Krátké, měkké pružiny; žádné náročné efekty (MacBook Air 2015).
hl.curve("htSoft",  { type = "bezier", points = { {0.22, 1}, {0.36, 1} } })
hl.curve("htSnap",  { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.05} } })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.2, spring = "easy",   style = "popin 90%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 2.2, bezier = "htSoft", style = "popin 90%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 4.0, spring = "easy" })
hl.animation({ leaf = "border",        enabled = true, speed = 6,   bezier = "htSoft" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 3.4, bezier = "htSoft", style = "{{$WS_ANIM}}" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 3.4, bezier = "htSoft", style = "{{$WS_ANIM}}" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 3.4, bezier = "htSoft", style = "{{$WS_ANIM}}" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3.6, bezier = "htSnap", style = "slidevert" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 3.0, bezier = "htSoft", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 2.0, bezier = "htSoft", style = "fade" })

--------------------------------------------------------- vrstvy (blur) ----
hl.layer_rule({ name = "ht-waybar",  match = { namespace = "^waybar$" },      blur = true, ignore_alpha = 0.25 })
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

------------------------------------------------- jednorázová inicializace ----
-- Zkratky a start widgetů se registrují jen při prvním načtení (ne při živém
-- přepnutí profilu přes `hyprctl eval`), aby se nezdvojovaly.
-- Záměrně ŽÁDNÉ spouštění příkazů v callbacku "config.reloaded" (zamrzalo Hyprland).
if not HYPRTHEME_INIT then
    HYPRTHEME_INIT = true
    -- původní zkratky zůstávají beze změny; tyto byly volné
    hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd("~/.local/bin/theme-menu"))
    hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("~/.local/bin/theme-wall --pick"))
    hl.on("hyprland.start", function()
        hl.exec_cmd('sleep 2; flock -n "$XDG_RUNTIME_DIR/hyprtheme-widgets.lock" python3 "$HOME/.local/share/hyprtheme/widgets/desktop-widgets.py" >>"$HOME/.cache/hyprtheme/widgets.log" 2>&1')
    end)
end

-- Moje prostředí z Archu (github.com/pomeranceu/hyprland-dotfiles) nad Nightdrive.
-- Nightdrive dál řídí sezení: přihlašovací obrazovku, lištu, notifikace, tapetu. Tady je vzhled, chování a domovská
-- plocha z Archu. Barvy, okraje, zaoblení a blur podle profilu přepisuje hyprtheme (30-hyprtheme.lua).
-- Celou vrstvu vypneš smazáním souborů 10-/20-/30-/40-*.lua v této složce.

---------------------------------------------------------------- vzhled (bez profilu) ----
hl.config({
    general = {
        gaps_in     = 5,
        gaps_out    = 15,
        border_size = 2,
        col = {
            active_border   = "rgba(ffffffff)",
            inactive_border = "rgba(595959aa)",
        },
    },
    decoration = {
        rounding         = 5,
        rounding_power   = 2,
        active_opacity   = 0.9,
        inactive_opacity = 0.9,
        blur = { enabled = true, size = 6, passes = 2, vibrancy = 0.1696 },
    },
    binds = {
        allow_workspace_cycles = true,   -- Alt+Tab = předchozí plocha
    },
})

---------------------------------------------------------------- animace ----
-- Nightdrive: posun ploch (slide), šuplík zespodu, prohození oken – zůstávají. Z Archu navíc otevírání a zavírání
-- oken (popin) a prolínání; vrstvy (menu lišty, notifikace) si animuje Quickshell sám, ty se nemění.
hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1},  {0.32, 1} } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5}, {0.75, 1} } })
hl.curve("linear",       { type = "bezier", points = { {0, 0},     {1, 1}    } })
hl.curve("easy",         { type = "spring", mass = 1, stiffness = 238.1191, dampening = 24.21279333 })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 4.1,  spring = "easy",         style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",     enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",    enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "border",     enabled = true, speed = 5.39, bezier = "easeOutQuint" })

---------------------------------------------------------------- okna ----
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

-- Lišta: rozmazané pozadí jen pod ostrůvky (jako Waybar s blur a ignore_alpha), ne v mezerách mezi nimi
hl.layer_rule({ name = "ht-bar-blur", match = { namespace = "^nightdrive-bar$" }, blur = true, ignore_alpha = 0.3 })

---------------------------------------------------------------- klávesnice ----
-- Levý Option a levý Command prohozené (altwin:swap_lalt_lwin): ⌘ je klávesa vedle Control, ⌥ vedle mezerníku.
-- caps:hyper,hyper:mod3 jsou Nightdrive (Caps Lock = Hyper), musí zůstat. Pravé klávesy se nemění.
hl.config({ input = { kb_options = "caps:hyper,hyper:mod3,altwin:swap_lalt_lwin" } })

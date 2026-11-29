-- Zkratky z Archu nad Nightdrive. Kde se kryjí, vyhrává Arch; zkratky Nightdrive, které nekolidují, zůstávají
-- (⌘Enter, ⌘D šuplík, ⌘⇧V schránka, ⌘⇧E emoji, ⌘Esc notifikace, ⌘Tab, ⌘⇧ + šipky, ⌘⌥S, mediální klávesy s OSD…).
-- Plochy jsou na fyzických klávesách (code:10 = klávesa s 1 … code:19 = s 0): česká klávesnice píše bez Shiftu
-- + ě š č ř ž ý á í é, takže "SUPER + 1" by nikdy nesedělo.

local HOME = os.getenv("HOME")
local function norm(k) return (k:gsub("%s", ""):upper()) end

-- Akce, kterou má Nightdrive na `keys` (stejná funkce, ne kopie)
local function action_of(keys)
    for _, b in ipairs(NIGHTDRIVE_BINDS) do
        if norm(b[1]) == norm(keys) then return b[2], b[3] end
    end
end
-- Odebere zkratku, i z NIGHTDRIVE_BINDS, aby ji menu lišty (submapa qsmenu) nevrátilo
local function drop(keys)
    hl.unbind(keys)
    -- Nightdrive dělá ke každé ⌥ zkratce kopii pro pravý ⌥ (MOD5, bindings.lua option_copy): pryč i s ní
    if keys:match("%f[%w]ALT%f[^%w]") then hl.unbind((keys:gsub("%f[%w]ALT%f[^%w]", "MOD5"))) end
    for i = #NIGHTDRIVE_BINDS, 1, -1 do
        if norm(NIGHTDRIVE_BINDS[i][1]) == norm(keys) then table.remove(NIGHTDRIVE_BINDS, i) end
    end
end
local function rebind(keys, action, opts)
    drop(keys)
    if action then hl.bind(keys, action, opts) end
end
-- Program z Archu, a když tu (zatím) není, náhrada
local function prefer(cmd, fallback)
    local bin = cmd:match("^(%S+)")
    return hl.dsp.exec_cmd("sh -c 'command -v " .. bin .. " >/dev/null && exec " .. cmd .. " || exec " .. fallback .. "'")
end

local launcher    = "qs ipc call launcher toggle"
local fileManager = "nautilus --new-window"
local browser     = action_of("SUPER + SHIFT + RETURN")
local mod = "SUPER"

---------------------------------------------------------------- z Archu ----
rebind("ALT + F4",            hl.dsp.window.close())
rebind(mod .. " + Q",         hl.dsp.exec_cmd("kitty"))
rebind(mod .. " + C",         hl.dsp.window.close())
rebind(mod .. " + M",         hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
rebind(mod .. " + E",         prefer("dolphin", fileManager))
rebind(mod .. " + V",         hl.dsp.window.float({ action = "toggle" }))
rebind(mod .. " + R",         prefer("hyprlauncher", launcher))
rebind(mod .. " + SPACE",     prefer("wofi --show drun", launcher))
rebind(mod .. " + P",         hl.dsp.window.pseudo())
rebind(mod .. " + J",         hl.dsp.layout("togglesplit"))
rebind(mod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
rebind(mod .. " + SHIFT + M", hl.dsp.window.move({ workspace = "special:magic" }))
rebind(mod .. " + H", function ()
    local ws = hl.get_active_workspace()
    if ws and tonumber(ws.id) == 11 then
        hl.dispatch(hl.dsp.focus({ workspace = "previous" }))
    else
        hl.dispatch(hl.dsp.focus({ workspace = 11 }))
    end
end)
rebind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
rebind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
rebind(mod .. " + SHIFT + S",  hl.dsp.exec_cmd(HOME .. "/.config/hypr/local.d/scripts/showcase-screenshot.sh clip"))   -- výřez do schránky (i na Home)
-- LibreWolf, dokud tu není, prohlížeč Nightdrive (jako ⌘⇧Enter)
rebind(mod .. " + SHIFT + F", function ()
    if os.execute("command -v librewolf >/dev/null 2>&1") then
        hl.dispatch(hl.dsp.exec_cmd("librewolf"))
    elseif browser then
        hl.dispatch(browser)
    end
end)
-- bez submap_universal: Nightdrive ji sám kopíruje do menu lišty (qsmenu) a Home má vlastní; dvě univerzální kopie
-- se spustily obě a přepnuly tam a hned zpátky
rebind("ALT + TAB",            hl.dsp.focus({ workspace = "previous" }))
rebind(mod .. " + SHIFT + T",  hl.dsp.exec_cmd(HOME .. "/.local/bin/theme-menu"))
rebind(mod .. " + SHIFT + W",  hl.dsp.exec_cmd(HOME .. "/.local/bin/theme-wall --pick"))
rebind("XF86LaunchB",          prefer("dolphin", fileManager))
rebind("F4",                   prefer("dolphin", fileManager))
-- Celá obrazovka: v Archu žádná zkratka nebyla a ⌘⇧F je LibreWolf, proto ⌘F (místo Ctrl+F z Nightdrive)
rebind(mod .. " + F",          hl.dsp.window.fullscreen(), { dont_inhibit = true })

-- Hlasitost: do 10 % po 1 %, výš po 5 % (scripts/volume); i na Home, ten si klávesy bere odsud
rebind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(HOME .. "/.config/hypr/local.d/scripts/volume up"),   { locked = true, repeating = true })
rebind("XF86AudioLowerVolume", hl.dsp.exec_cmd(HOME .. "/.config/hypr/local.d/scripts/volume down"), { locked = true, repeating = true })

-- Klávesa hledání (lupa na F4, XF86Search): výchozí prohlížeč (jako ⌘⇧Enter; Nightdrive tu měl spouštěč, ten je na ⌘Space)
if browser then rebind("XF86Search", browser) end

-- F5 (mikrofon): diktování jako na macOS – ťuknutí zapne a další ťuknutí vypne, podržení = mluvit, dokud držíš
-- (local.d/scripts/dictate-tap nad Nightdrive scripts/dictate; potřebuje Voxtype, docs/dictation.md)
drop("XF86AudioMicMute")
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd(HOME .. "/.config/hypr/local.d/scripts/dictate-tap down"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd(HOME .. "/.config/hypr/local.d/scripts/dictate-tap up"),
        { locked = true, release = true, transparent = true })

-- ⌘W ponechán zrušený (dřívější úprava)
drop(mod .. " + W")

---------------------------------------------------------------- plochy ----
-- ⌘1–0 přepnout, ⌘⇧1–0 přesunout okno (Arch), ⌘⌥1–0 přesunout všechna okna (Nightdrive) – akce převzaté od Nightdrive
for i = 1, 10 do
    local key, code = tostring(i % 10), "code:" .. (9 + i)
    for _, m in ipairs({ "", "SHIFT + ", "ALT + " }) do
        local action, opts = action_of(mod .. " + " .. m .. key)
        drop(mod .. " + " .. m .. key)
        drop(mod .. " + " .. m .. code)
        if action then hl.bind(mod .. " + " .. m .. code, action, opts) end
    end
end

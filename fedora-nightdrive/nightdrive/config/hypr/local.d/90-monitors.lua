-- Dva displeje (notebook + monitor) jako jedna sada ploch:
--   ⌘1–⌘0          plocha 1–10 na displeji, kde pracuješ (fokus). Když ji ukazuje druhý displej, tenhle ho
--                  zrcadlí (oba stejná plocha); jiná plocha zrcadlení zase ukončí (scripts/ws-go)
--   ⌘` / ⌘⌃↑ ⌘⌃↓   fokus na druhý displej (↑ monitor, ↓ notebook pod ním)
--   ⌘⇧` / ⌘⇧⌃↑↓    okno na druhý displej
--   ⌘⌃M            zrcadlení ručně: monitor ukazuje totéž co notebook (zapnout / vypnout)
-- Nightdrive jinak drží 1–9 na monitoru a 10 na notebooku (hyprland.lua); tohle to přebíjí za běhu.
local HOME = os.getenv("HOME")
local mod  = "SUPER"
local function norm(k) return (k:gsub("%s", ""):upper()) end
local function rebind(keys, action, opts)   -- i z NIGHTDRIVE_BINDS, ať menu lišty (qsmenu) nebere starou akci
    hl.unbind(keys)
    for i = #NIGHTDRIVE_BINDS, 1, -1 do
        if norm(NIGHTDRIVE_BINDS[i][1]) == norm(keys) then table.remove(NIGHTDRIVE_BINDS, i) end
    end
    hl.bind(keys, action, opts)
end

-- ⌘1–⌘0 na fyzických klávesách (code:10–19, česká klávesnice jako v 20-keys.lua)
for i = 1, 10 do
    rebind(mod .. " + code:" .. (9 + i), hl.dsp.exec_cmd(HOME .. "/.config/hypr/local.d/scripts/ws-go " .. i))
end

-- Druhý displej: ` (klávesa pod Esc) a šipky (notebook je pod monitorem)
rebind(mod .. " + code:49",          hl.dsp.focus({ monitor = "+1" }))
rebind(mod .. " + CTRL + up",        hl.dsp.focus({ monitor = "u" }))
rebind(mod .. " + CTRL + down",      hl.dsp.focus({ monitor = "d" }))
rebind(mod .. " + SHIFT + code:49",  hl.dsp.window.move({ monitor = "+1" }))
rebind(mod .. " + SHIFT + CTRL + up",   hl.dsp.window.move({ monitor = "u" }))
rebind(mod .. " + SHIFT + CTRL + down", hl.dsp.window.move({ monitor = "d" }))

-- Zrcadlení (stav: ~/.local/state/nightdrive/mirror = "<zrcadlící> <zdroj>", píše ho ws-go a ⌘⌃M)
local mirrorState = HOME .. "/.local/state/nightdrive/mirror"
local f = io.open(mirrorState)
local mirroring = false
if f then
    local line = f:read("l") or ""; f:close()
    local mirror, source = line:match("^(%S+)%s+(%S+)$")
    if mirror then
        mirroring = true
        hl.monitor({ output = mirror, mode = "preferred", position = "auto", scale = 1, mirror = source })
    end
end
-- Zrcadlený displej Hyprland hlásí jako odpojený a znovu připojený: Nightdrive by pak plochy přerovnal
-- (notebook na 10, 1–9 na monitor), proto se při zrcadlení nepřerovnává
local arrange = NightdriveArrangeWorkspaces
local noArrange = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/ws-go-noarrange"
function NightdriveArrangeWorkspaces()
    local g = io.open(mirrorState)
    if g then g:close(); return end
    -- přepnutí zrcadlení (ws-go zapíše čas): do 15 s to není nově zapojený monitor
    local h = io.open(noArrange)
    if h then
        local t = tonumber(h:read("l") or "") or 0; h:close(); os.remove(noArrange)
        if os.time() - t < 15 then return end
    end
    arrange()
end
rebind(mod .. " + CTRL + M", hl.dsp.exec_cmd(HOME .. "/.config/hypr/local.d/scripts/ws-go mirror"))

-- Sdílená plocha (ws-go, stav ~/.local/state/nightdrive/share = "<kopie> <zdroj> <N>"): nový terminál na ploše N
-- dostane kopii i na druhém displeji, jiná aplikace přepne sdílení na zrcadlení
local shareState = HOME .. "/.local/state/nightdrive/share"
local wsGo = HOME .. "/.config/hypr/local.d/scripts/ws-go"
hl.on("window.open", function (w)
    local f = io.open(shareState)
    if not f then return end
    local n = tonumber((f:read("l") or ""):match("(%d+)$")); f:close()
    if not (w and n and w.workspace and w.workspace.id == n) then return end
    if w.class == "kitty" then hl.exec_cmd(wsGo .. " share-add")
    elseif w.class ~= "kitty-share" then hl.exec_cmd(wsGo .. " share-end-mirror") end
end)

-- Režim „každý displej své plochy“ (⌘⌃D, ws-go mode): notebook má plochy 21–29, v liště pojmenované 1–9
for i = 1, 9 do hl.workspace_rule({ workspace = tostring(20 + i), default_name = tostring(i) }) end
rebind(mod .. " + CTRL + D", hl.dsp.exec_cmd(wsGo .. " mode"))
-- ⌘⇧1–9: okno na plochu 1–9 (v režimu „své plochy“ té na displeji s fokusem)
for i = 1, 10 do
    rebind(mod .. " + SHIFT + code:" .. (9 + i), hl.dsp.exec_cmd(wsGo .. " move " .. i))
end

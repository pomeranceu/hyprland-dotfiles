-- Úspora baterie: na baterii displej 60 Hz, na nabíječce 120 Hz (jako macOS). 120 Hz stojí na baterii ~0,5–1 W.
-- Při každém načtení konfigurace podle macsmc-ac; scripts/power-watch ji načte znovu při (od)pojení nabíječky.
-- Vypnutí: smaž tenhle soubor (a hyprctl reload).
local function onAC()
    local f = io.open("/sys/class/power_supply/macsmc-ac/online")
    if not f then return true end
    local v = f:read("l"); f:close()
    return v == "1"
end
-- Měřítko z menu Display (~/.local/state/nightdrive/display), jinak současné: m.scale je to před načtením, takže
-- samo by volbu z menu na baterii vždycky přepsalo
local function savedScale(output)
    local f = io.open(os.getenv("HOME") .. "/.local/state/nightdrive/display")
    if not f then return nil end
    local s
    for line in f:lines() do
        local o, v = line:match("^(%S+)%s+([%d.]+)$")
        if o == output then s = tonumber(v) end
    end
    f:close()
    return s
end
if not onAC() then
    for _, m in ipairs(hl.get_monitors() or {}) do
        if m.name == "eDP-1" then
            hl.monitor({ output = "eDP-1", mode = m.width .. "x" .. m.height .. "@60", position = "auto",
                         scale = savedScale("eDP-1") or m.scale })
        end
    end
end

-- Hlídač nabíječky se spouští se sezením (po přihlášení), jen jednou
local sessionStartPower = NightdriveLocked
function NightdriveLocked()
    sessionStartPower()
    hl.exec_cmd('flock -n "$XDG_RUNTIME_DIR/power-watch.lock" "$HOME/.config/hypr/local.d/scripts/power-watch"')
end

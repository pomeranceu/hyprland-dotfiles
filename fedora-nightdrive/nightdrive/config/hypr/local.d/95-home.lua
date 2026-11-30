-- Domovská plocha (11, ⌘H) z Archu: fastfetch a matrix, skrytý kurzor, vypnutý touchpad, klávesy jen na odchod.
-- Po přihlášení se otevře jako první. Okna potřebují fastfetch a cmatrix; dokud nejsou nainstalované, plocha je prázdná.
-- Načítá se po 90-monitors.lua: jeho rebind() (hl.unbind) by jinak smazal ⌘1–⌘0 i z podmapy "showcase".

local HOME      = os.getenv("HOME")
local TRACKPAD  = "apple-spi-trackpad"   -- na Archu (MacBook Air 2015) bcm5974
local SCRIPTS   = HOME .. "/.config/hypr/local.d/scripts"
local UNLOCKED  = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/nightdrive-apps-started"
local mod = "SUPER"

-- Podmapa domovské plochy. NIGHTDRIVE_IN_SUBMAP: její klávesy (catchall) nepatří do menu lišty Nightdrive
NIGHTDRIVE_IN_SUBMAP = true
hl.define_submap("showcase", function()
    for i = 1, 10 do
        local target = i
        hl.bind(mod .. " + code:" .. (9 + i), function()
            hl.dispatch(hl.dsp.focus({ workspace = target }))
        end)
    end
    hl.bind(mod .. " + ESCAPE", function() hl.dispatch(hl.dsp.focus({ workspace = 1 })) end)   -- nouzový návrat
    -- Screenshoty jako jinde v Nightdrive (výřez, okno, celá obrazovka do schránky); skript na tu chvíli zapne
    -- trackpad a kurzor a pustí klávesy, pak vrátí Home
    hl.bind(mod .. " + SHIFT + S",       hl.dsp.exec_cmd(SCRIPTS .. "/showcase-screenshot.sh clip"))
    hl.bind(mod .. " + ALT + S",         hl.dsp.exec_cmd(SCRIPTS .. "/showcase-screenshot.sh winclip"))
    hl.bind(mod .. " + ALT + SHIFT + S", hl.dsp.exec_cmd(SCRIPTS .. "/showcase-screenshot.sh fullclip"))
    hl.bind(mod .. " + H", function()
        hl.dispatch(hl.dsp.focus({ workspace = "previous" }))
        hl.dispatch(hl.dsp.submap("reset"))
    end)
    hl.bind("ALT + TAB", hl.dsp.focus({ workspace = "previous" }))
    -- Mediální klávesy i na Home (stejné jako Nightdrive, s OSD)
    for _, k in ipairs({ "XF86AudioRaiseVolume", "XF86AudioLowerVolume", "XF86AudioMute", "XF86MonBrightnessUp",
                         "XF86MonBrightnessDown", mod .. " + XF86MonBrightnessUp", mod .. " + XF86MonBrightnessDown",
                         "XF86AudioPlay", "XF86AudioPause", "XF86AudioNext", "XF86AudioPrev" }) do
        for _, b in ipairs(NIGHTDRIVE_BINDS) do
            if b[1] == k then hl.bind(k, b[2], b[3]) end
        end
    end
    hl.bind("catchall", function() end)
end)
NIGHTDRIVE_IN_SUBMAP = false

local originalCursorTimeout = hl.get_config("cursor.inactive_timeout") or 0
local inShowcase = false

local function hasWindow(className)
    for _, win in ipairs(hl.get_windows()) do
        if win.class == className then return true end
    end
    return false
end
local function unlocked()
    local f = io.open(UNLOCKED)
    if f then f:close() end
    return f ~= nil
end

local function homeSync(ws)
    if not unlocked() then return end   -- pod přihlašovací obrazovkou Nightdrive nic neměnit (podmapa "boot")
    ws = ws or hl.get_active_workspace()
    if not ws then return end
    local isHome = tonumber(ws.id) == 11 or tostring(ws.name or "") == "11"

    if isHome then
        os.execute("pkill -CONT -x cmatrix >/dev/null 2>&1")
        local cursor = hl.get_cursor_pos()
        if cursor then hl.dispatch(hl.dsp.cursor.move({ x = cursor.x, y = cursor.y + 50 })) end
        hl.device({ name = TRACKPAD, enabled = false })
        hl.config({ cursor = { inactive_timeout = 1 } })
        hl.dispatch(hl.dsp.submap("showcase"))
        inShowcase = true

        if not hasWindow("home-fastfetch") then
            hl.exec_cmd('sh -c \'command -v fastfetch >/dev/null || exit 0; exec flock -n "$XDG_RUNTIME_DIR/hyprtheme-home-ff.lock" '
                .. 'kitty --class=home-fastfetch --title="SYSTEM" --override=background_opacity=0.35 --override=font_size=12 '
                .. 'bash --noprofile --norc "' .. SCRIPTS .. '/showcase-fastfetch.sh"\'', { workspace = "11 silent" })
        end
        if not hasWindow("home-matrix") and not (HYPRTHEME and HYPRTHEME.home_matrix == false) then
            hl.exec_cmd('sh -c \'command -v cmatrix >/dev/null || exit 0; exec flock -n "$XDG_RUNTIME_DIR/hyprtheme-home-matrix.lock" '
                .. 'kitty --config="' .. HOME .. '/.config/hyprtheme/kitty-matrix.conf" --class=home-matrix --title=MATRIX -- cmatrix -C '
                .. ((HYPRTHEME and HYPRTHEME.matrix_color) or "cyan") .. ' -b -u 8\'', { workspace = "11 silent" })
        end
    elseif inShowcase then
        os.execute("pkill -STOP -x cmatrix >/dev/null 2>&1")
        hl.device({ name = TRACKPAD, enabled = true })
        hl.config({ cursor = { inactive_timeout = originalCursorTimeout } })
        hl.dispatch(hl.dsp.submap("reset"))
        inShowcase = false
    end
end
hl.on("workspace.active", homeSync)
hl.on("config.reloaded", function() homeSync() end)

-- Okna Home: plovoucí na ploše 11 (rozměry a barvy podle profilu v hyprtheme.lua)
-- Poloha a velikost podle profilu (HYPRTHEME.home_ff / home_mx z hyprtheme.lua), nastavené při otevření okna:
-- pravidlo okna se stejným jménem Hyprland po změně profilu nepřepíše. fastfetch má větší písmo (12), proto
-- nejmenší rozměr 44 % × 51 % (výpis 73 znaků); profil s větším oknem (admin) dostane své.
local HOME_FF_MIN = { w = 0.44, h = 0.51 }
local function placeHome(win)
    if not (win and HYPRTHEME and win.monitor) then return end
    local g = win.class == "home-fastfetch" and HYPRTHEME.home_ff or win.class == "home-matrix" and HYPRTHEME.home_mx
    if not g then return end
    local m = win.monitor
    local mw, mh = m.width / m.scale, m.height / m.scale
    local w, h = g.w, g.h
    if win.class == "home-fastfetch" then w, h = math.max(w, HOME_FF_MIN.w), math.max(h, HOME_FF_MIN.h) end
    local addr = "address:" .. win.address
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(mw * w), y = math.floor(mh * h), exact = true, window = addr }))
    hl.dispatch(hl.dsp.window.move({ x = (m.x or 0) + math.floor(mw * g.x), y = (m.y or 0) + math.floor(mh * g.y), exact = true, window = addr }))
end
hl.on("window.open", function(win)
    if not (win and win.class) then return end
    if win.class == "home-fastfetch" or win.class == "home-matrix" then
        hl.timer(function() placeHome(win) end, { timeout = 60, type = "oneshot" })
    end
end)
for _, c in ipairs({ "home-fastfetch", "home-matrix" }) do
    hl.window_rule({ name = c .. "-window", match = { class = "^" .. c .. "$" }, float = true, workspace = "11 silent",
                     rounding = 12, border_size = 2 })
end

-- Po přihlášení (Nightdrive: po zadání hesla) se otevře Home
local loginApps = NightdriveUnlocked
function NightdriveUnlocked()
    loginApps()
    hl.dispatch(hl.dsp.focus({ workspace = 11 }))
end

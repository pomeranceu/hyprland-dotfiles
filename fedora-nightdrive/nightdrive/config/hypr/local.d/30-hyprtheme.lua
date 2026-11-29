-- hyprtheme: vzhled podle aktivního profilu (theme-apply <profil> zapíše ~/.config/hyprtheme/hyprtheme.lua).
-- Pojistka z Archu: když se Hyprland po načtení hyprtheme nepotvrdí (zamrznutí/pád), další start hyprtheme
-- přeskočí a naběhne vzhled bez profilu. Znovu zapne: theme-apply.
local home    = os.getenv("HOME")
local f       = home .. "/.config/hyprtheme/hyprtheme.lua"
local pending = home .. "/.cache/hyprtheme/lua-pending"
local failed  = home .. "/.cache/hyprtheme/lua-failed"
local function exists(p) local h = io.open(p, "r"); if h then h:close(); return true end; return false end
local sig = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or ""
if exists(pending) then
    local h = io.open(pending, "r"); local prev = h:read("a") or ""; h:close()
    if prev ~= sig then os.rename(pending, failed) end   -- předchozí relace se nepotvrdila
end
if exists(f) and not exists(failed) then
    os.execute('mkdir -p "' .. home .. '/.cache/hyprtheme"')
    local w = io.open(pending, "w"); if w then w:write(sig); w:close() end
    dofile(f)
    hl.timer(function() os.remove(pending) end, { timeout = 20000, type = "oneshot" })
end

-- Po přihlášení: Nightdrive při startu sezení zapíše svoje barvy (theme apply) a okraje (look.lua). Pak se znovu
-- použijí barvy profilu (lišta, menu, notifikace, okraje) a spustí widgety na ploše (jen s gtk-layer-shell).
local sessionStart = NightdriveLocked
function NightdriveLocked()
    sessionStart()
    if exists(home .. "/.config/hyprtheme/palette.json") then
        hl.exec_cmd("sh -c 'sleep 3; exec \"$HOME/.local/share/hyprtheme/bin/theme-nightdrive-sync\"'")
    end
    hl.exec_cmd("sh -c 'sleep 2; python3 -c \"import gi; gi.require_version(\\\"GtkLayerShell\\\", \\\"0.1\\\")\" 2>/dev/null || exit 0; "
        .. "mkdir -p \"$HOME/.cache/hyprtheme\"; exec flock -n \"$XDG_RUNTIME_DIR/hyprtheme-widgets.lock\" python3 \"$HOME/.local/share/hyprtheme/widgets/desktop-widgets.py\" >>\"$HOME/.cache/hyprtheme/widgets.log\" 2>&1'")
end

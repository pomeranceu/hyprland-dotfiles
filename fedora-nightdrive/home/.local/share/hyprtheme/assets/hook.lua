-- BEGIN HYPRTHEME (theme-apply) – vzhled podle aktivního profilu.
-- Smazáním tohoto bloku (nebo `theme-restore original`) se vrátí původní vzhled.
-- Pojistka: když se Hyprland po načtení hyprtheme nepotvrdí (zamrznutí/pád),
-- další start hyprtheme přeskočí a naběhne původní vzhled. Znovu zapne: theme-apply.
do
    local home    = os.getenv("HOME")
    local f       = home .. "/.config/hypr/hyprtheme.lua"
    local pending = home .. "/.cache/hyprtheme/lua-pending"
    local failed  = home .. "/.cache/hyprtheme/lua-failed"
    local function exists(p) local h = io.open(p, "r"); if h then h:close(); return true end; return false end
    local sig     = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or ""
    if exists(pending) then
        local h = io.open(pending, "r"); local prev = h:read("a") or ""; h:close()
        if prev ~= sig then os.rename(pending, failed) end   -- předchozí relace se nepotvrdila
    end
    if exists(f) and not exists(failed) then
        os.execute('mkdir -p "' .. home .. '/.cache/hyprtheme"')
        local w = io.open(pending, "w"); if w then w:write(sig); w:close() end
        dofile(f)
        -- časovač běží v hlavním vlákně: proběhne jen tehdy, když Hyprland opravdu běží
        hl.timer(function() os.remove(pending) end, { timeout = 20000, type = "oneshot" })
    end
end
-- END HYPRTHEME

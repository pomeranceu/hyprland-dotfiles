-- Hlídače spouštěné se sezením (po přihlášení), každý jen jednou:
--   privacy-watch  indikátor mikrofonu/kamery v liště podle událostí PipeWire místo dotazování každé 2 s
--   bt-idle-off    na baterii vypne Bluetooth po 10 min bez připojeného zařízení
local sessionStartWatchers = NightdriveLocked
function NightdriveLocked()
    sessionStartWatchers()
    hl.exec_cmd('flock -n "$XDG_RUNTIME_DIR/privacy-watch.lock" "$HOME/.config/hypr/local.d/scripts/privacy-watch"')
    hl.exec_cmd('flock -n "$XDG_RUNTIME_DIR/bt-idle-off.lock" "$HOME/.config/hypr/local.d/scripts/bt-idle-off"')
end

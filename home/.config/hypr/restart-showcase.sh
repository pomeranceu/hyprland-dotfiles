#!/usr/bin/env bash

# Odejdeme z výstavní plochy, aby se obnovilo ovládání.
hyprctl dispatch 'hl.dsp.focus({ workspace = 1 })' >/dev/null 2>&1
sleep 1

# Zavřeme stará okna Fastfetch a Matrixu.
python - <<'PY'
import json
import subprocess

clients = json.loads(subprocess.check_output(
    ["hyprctl", "-j", "clients"], text=True
))

for c in clients:
    if c.get("class") in ("home-fastfetch", "home-matrix"):
        address = c.get("address")
        if address:
            subprocess.run([
                "hyprctl", "dispatch", "closewindow",
                f"address:{address}"
            ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
PY

sleep 1

# Návrat spustí výstavní plochu znovu podle aktuální konfigurace.
hyprctl dispatch 'hl.dsp.focus({ workspace = 11 })'

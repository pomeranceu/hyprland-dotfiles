#!/usr/bin/env python3
import json
import subprocess
import sys

n = int(sys.argv[1])

try:
    raw = subprocess.check_output(
        ["hyprctl", "-j", "activeworkspace"],
        text=True, stderr=subprocess.DEVNULL, timeout=2
    )
    ws = json.loads(raw)
    active = str(ws.get("name", "")) == str(n) or str(ws.get("id", "")) == str(n)
except Exception:
    active = False

print(json.dumps({
    "text": str(n),
    "class": "active" if active else "inactive",
    "tooltip": f"Pracovní plocha {n}" +
               (" — aktivní" if active else " — kliknutím přepnout")
}))

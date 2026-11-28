#!/usr/bin/env python3
import json, subprocess
try:
    ws = json.loads(subprocess.check_output(
        ["hyprctl", "-j", "activeworkspace"], text=True, timeout=2
    ))
    active = int(ws.get("id", 0)) == 11
except Exception:
    active = False
print(json.dumps({
    "text": "",
    "class": "active" if active else "inactive",
    "tooltip": "Domovská plocha" if active else "Otevřít domovskou plochu"
}, ensure_ascii=False))

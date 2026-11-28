#!/usr/bin/env python3
import getpass, json
name = getpass.getuser()
print(json.dumps({
    "text": "  " + name,
    "tooltip": "Přihlášený uživatel: " + name
}, ensure_ascii=False))

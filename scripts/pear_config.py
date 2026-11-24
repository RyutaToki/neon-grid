#!/usr/bin/env python3
"""Activa en Pear Desktop el complemento que publica MPRIS, para que la playlist pueda verlo y controlarlo.
Pear debe estar cerrado. Se puede desactivar en Pear: Complementos > Atajos."""
import json, pathlib
d = pathlib.Path.home() / ".config/YouTube Music"
d.mkdir(parents=True, exist_ok=True)
f = d / "config.json"
c = json.loads(f.read_text()) if f.exists() else {}
c.setdefault("plugins", {}).setdefault("shortcuts", {})["enabled"] = True
f.write_text(json.dumps(c, indent=2, ensure_ascii=False))
print("shortcuts activado en", f)

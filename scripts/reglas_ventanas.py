#!/usr/bin/env python3
"""Añade a kwinrulesrc las reglas de transparencia, respetando las que ya existan."""
import subprocess
ACTIVA, INACTIVA = "88", "78"
APPS = {"neongrid-archivos": ("Transparencia Archivos", "org.kde.dolphin"),
        "neongrid-editor": ("Transparencia Editor", "org.kde.kate"),
        "neongrid-ajustes": ("Transparencia Ajustes", "systemsettings")}
def lee(g, k):
    return subprocess.run(["kreadconfig6", "--file", "kwinrulesrc", "--group", g, "--key", k], capture_output=True, text=True).stdout.strip()
def es(g, k, v):
    subprocess.run(["kwriteconfig6", "--file", "kwinrulesrc", "--group", g, "--key", k, v], check=True)
reglas = [r for r in lee("General", "rules").split(",") if r]
for rid, (nombre, clase) in APPS.items():
    for k, v in {"Description": nombre, "wmclass": clase, "wmclassmatch": "1", "wmclasscomplete": "false", "types": "1",
                 "opacityactive": ACTIVA, "opacityactiverule": "2", "opacityinactive": INACTIVA, "opacityinactiverule": "2"}.items():
        es(rid, k, v)
    if rid not in reglas:
        reglas.append(rid)
es("General", "rules", ",".join(reglas))
es("General", "count", str(len(reglas)))

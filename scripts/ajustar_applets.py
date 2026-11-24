#!/usr/bin/env python3
"""Con Plasma parado: pliega la bandeja y fija las posiciones de los widgets del escritorio."""
import json, os, re, subprocess
F = os.path.expanduser("~/.config/plasma-org.kde.plasma.desktop-appletsrc")
t = open(F, encoding="utf-8").read()

def kw(grupos, clave, valor):
    a = ["kwriteconfig6", "--file", F]
    for g in grupos: a += ["--group", str(g)]
    subprocess.run(a + ["--key", clave, valor], check=True)

def b(*a):
    r = subprocess.run(["busctl", "--user", "--json=short", "--timeout=1", *a], capture_output=True, text=True)
    return json.loads(r.stdout) if r.stdout.strip() else None

# Identificadores de los iconos de aplicaciones en la bandeja
sni = []
reg = b("get-property", "org.kde.StatusNotifierWatcher", "/StatusNotifierWatcher", "org.kde.StatusNotifierWatcher", "RegisteredStatusNotifierItems")
for it in (reg or {"data": []})["data"]:
    n, p = it.split("/", 1)
    v = b("get-property", n, "/" + p, "org.kde.StatusNotifierItem", "Id")
    if v: sni.append(v["data"])

m = re.search(r"^\[Containments\]\[(\d+)\]\[Applets\]\[(\d+)\]\[General\]\n(?:(?!^\[).*\n)*?knownItems=(.*)$", t, re.M)
if m:
    g = ["Containments", m.group(1), "Applets", m.group(2), "General"]
    kw(g, "hiddenItems", ",".join([m.group(3)] + sni))
    kw(g, "shownItems", "")
    kw(g, "showAllItems", "false")

# plugin -> applets del escritorio, en orden
esc = re.search(r"^\[Containments\]\[(\d+)\]\n(?:(?!^\[).*\n)*?plugin=org\.kde\.plasma\.folder", t, re.M).group(1)
ap = re.findall(r"^\[Containments\]\[%s\]\[Applets\]\[(\d+)\]\n(?:(?!^\[).*\n)*?plugin=(\S+)" % esc, t, re.M)
# Tamaño de pantalla real: en otra resolución la columna y las escuadras siguen pegadas a sus bordes.
W, H = 1920, 1080
try:
    sal = json.loads(subprocess.run(["kscreen-doctor", "-j"], capture_output=True, text=True).stdout)
    o = next(o for o in sal["outputs"] if o.get("enabled"))
    esc_p = o.get("scale", 1) or 1
    W, H = int(o["size"]["width"] / esc_p), int(o["size"]["height"] / esc_p)
except Exception:
    pass
cel = lambda v: int(v // 16) * 16
# Plasma mide estas coordenadas desde el borde de los paneles (66 y 45 px), aunque se aparten.
col = cel(W - 384 - 16)   # columna derecha a 16 px del borde
pos = {"org.neongrid.consumo": [(col, 32, 384, 240)],
       "org.neongrid.playlist": [(col, 272, 384, 416)],
       "org.neongrid.perifericos": [(col, 688, 384, 208)],
       "org.neongrid.escuadra": [(0, cel(H - 45 - 72), 64, 64), (cel(W - 66 - 64), cel(H - 45 - 72), 64, 64)]}
geo = ""
for aid, pl in ap:
    if pos.get(pl):
        x, y, w, h = pos[pl].pop(0)
        geo += f"Applet-{aid}:{x},{y},{w},{h},0;"
kw(["Containments", esc], f"ItemGeometries-{W}x{H}", geo)
kw(["Containments", esc], "ItemGeometriesHorizontal", geo)
print("geometria:", geo)

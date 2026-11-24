#!/usr/bin/env python3
"""Lista en JSON las aplicaciones instaladas, para el menú TODAS."""
import json, re, shutil, unicodedata
from pathlib import Path

CATEGORIAS = [("Game", "JUEGOS"), ("Network", "INTERNET"), ("AudioVideo", "MULTIMEDIA"), ("Audio", "MULTIMEDIA"), ("Video", "MULTIMEDIA"),
              ("Office", "OFICINA"), ("Graphics", "GRÁFICOS"), ("Development", "DESARROLLO"), ("Settings", "SISTEMA"),
              ("System", "SISTEMA"), ("Utility", "UTILIDADES")]


def lee(f):
    d, dentro = {}, False
    try:
        lineas = f.read_text(errors="replace").splitlines()
    except OSError:
        return d
    for l in lineas:
        if l.startswith("["):
            dentro = l.strip() == "[Desktop Entry]"
        elif dentro and "=" in l and not l.startswith("#"):
            k, v = l.split("=", 1)
            d.setdefault(k.strip(), v.strip())
    return d


def plano(t):
    return "".join(c for c in unicodedata.normalize("NFD", t.lower()) if not unicodedata.combining(c))


def main():
    casa = Path.home()
    carpetas = [casa / ".local/share/applications", casa / ".local/share/flatpak/exports/share/applications",
                Path("/var/lib/flatpak/exports/share/applications"), Path("/usr/local/share/applications"), Path("/usr/share/applications")]
    salida, vistos = [], set()
    for c in carpetas:
        if not c.is_dir():
            continue
        for f in sorted(c.rglob("*.desktop")):
            ident = str(f.relative_to(c))[:-8].replace("/", "-")
            if ident in vistos:
                continue
            vistos.add(ident)   # la primera carpeta manda, también para ocultar
            d = lee(f)
            if d.get("Type") != "Application" or d.get("NoDisplay") == "true" or d.get("Hidden") == "true":
                continue
            solo = [x for x in d.get("OnlyShowIn", "").split(";") if x]
            if (solo and "KDE" not in solo) or "KDE" in d.get("NotShowIn", "").split(";"):
                continue
            if d.get("TryExec") and not shutil.which(d["TryExec"]):
                continue
            if not re.fullmatch(r"[\w.+-]+", ident):
                continue
            cats = d.get("Categories", "").split(";")
            cat = next((n for k, n in CATEGORIAS if k in cats), "OTROS")
            nombre = d.get("Name[es]") or d.get("Name") or ident
            desc = d.get("GenericName[es]") or d.get("Comment[es]") or d.get("GenericName") or d.get("Comment") or ""
            salida.append({"id": ident, "nombre": nombre, "desc": desc, "icono": d.get("Icon", "") or "application-x-executable",
                           "cat": cat, "busca": plano(nombre + " " + desc + " " + d.get("Keywords[es]", d.get("Keywords", "")))})
    salida.sort(key=lambda a: plano(a["nombre"]))
    print(json.dumps(salida, ensure_ascii=False))


if __name__ == "__main__":
    main()

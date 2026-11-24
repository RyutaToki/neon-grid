#!/usr/bin/env python3
"""Hub de juegos: busca lo instalado (Steam y aplicaciones de la categoría Game) y abre el carrusel.
    hub.py                 abre el carrusel
    hub.py --listar        imprime los juegos en JSON, sin abrir nada
    hub.py --raiz DIR      busca como si DIR fuera la carpeta personal (para pruebas)
"""
import argparse, fcntl, json, os, re, subprocess
from pathlib import Path

# Programas de Steam que no son juegos
NO_JUEGOS_STEAM = re.compile(r"^(proton\b|steam linux runtime|steamworks common|steamvr$)", re.I)
# Lanzadores: no son juegos en sí
LANZADORES = {"steam", "net.lutris.lutris", "lutris", "heroic", "com.heroicgameslauncher.hgl", "com.valvesoftware.steam",
              "com.usebottles.bottles", "io.itch.itch", "itch", "protonup-qt", "net.davidotek.pupgui2", "gamescope"}


def vdf_valores(texto, clave):
    return re.findall(r'"%s"\s+"([^"]*)"' % re.escape(clave), texto, re.I)


def bibliotecas(casa):
    raices = []
    for r in (casa / ".local/share/Steam", casa / ".steam/steam", casa / ".var/app/com.valvesoftware.Steam/data/Steam"):
        if (r / "steamapps").is_dir():
            real = r.resolve()
            if real not in raices:
                raices.append(real)
    libs = list(raices)
    for r in raices:
        f = r / "steamapps/libraryfolders.vdf"
        if f.is_file():
            for ruta in vdf_valores(f.read_text(errors="replace"), "path"):
                real = Path(ruta.replace("\\\\", "/")).expanduser()
                if real.is_dir():
                    real = real.resolve()
                    if real not in libs:
                        libs.append(real)
    return raices, libs


def caratula(raices, appid):
    for r in raices:
        c = r / "appcache/librarycache"
        for f in (c / f"{appid}_library_600x900.jpg", c / appid / "library_600x900.jpg"):
            if f.is_file():
                return str(f)
        sub = c / appid
        if sub.is_dir():
            for patron in ("library_600x900*", "**/library_600x900*", "library_capsule*", "**/library_capsule*",
                           "header*", "**/header*"):
                hallados = sorted(sub.glob(patron))
                if hallados:
                    return str(hallados[0])
        f = c / f"{appid}_header.jpg"
        if f.is_file():
            return str(f)
    return ""


def imagen_ancha(raices, appid, nombre):
    """Imagen horizontal de la caché de Steam (library_hero, logo o header) para la cuadrícula."""
    for r in raices:
        c = r / "appcache/librarycache"
        for f in (c / f"{appid}_{nombre}.jpg", c / f"{appid}_{nombre}.png"):
            if f.is_file():
                return str(f)
        sub = c / appid
        if sub.is_dir():
            for patron in (f"{nombre}.*", f"**/{nombre}.*", f"library_{nombre}.*", f"**/library_{nombre}.*"):
                hallados = sorted(sub.glob(patron))
                if hallados:
                    return str(hallados[0])
    return ""


def juegos_steam(casa):
    raices, libs = bibliotecas(casa)
    salida, vistos = [], set()
    for lib in libs:
        for m in sorted((lib / "steamapps").glob("appmanifest_*.acf")):
            t = m.read_text(errors="replace")
            appid = (vdf_valores(t, "appid") or [""])[0]
            nombre = (vdf_valores(t, "name") or [""])[0]
            estado = int((vdf_valores(t, "StateFlags") or ["0"])[0] or 0)
            if not appid or not nombre or appid in vistos or NO_JUEGOS_STEAM.search(nombre):
                continue
            if not estado & 4:   # 4 = instalado por completo
                continue
            vistos.add(appid)
            salida.append({"nombre": nombre, "origen": "STEAM", "caratula": caratula(raices, appid), "icono": "",
                           "fondo": imagen_ancha(raices, appid, "hero"), "logo": imagen_ancha(raices, appid, "logo"),
                           "cabecera": imagen_ancha(raices, appid, "header"),
                           "orden": ["steam", f"steam://rungameid/{appid}"]})
    return salida


def lee_atajos(f):
    """Lee el shortcuts.vdf binario de Steam y devuelve sus entradas como diccionarios."""
    d = f.read_bytes()
    i = 0

    def cadena():
        nonlocal i
        fin = d.index(b"\0", i)
        s = d[i:fin].decode("utf-8", "replace")
        i = fin + 1
        return s

    def mapa():
        nonlocal i
        salida = {}
        while True:
            tipo = d[i]
            i += 1
            if tipo == 8:
                return salida
            clave = cadena()
            if tipo == 0:
                salida[clave] = mapa()
            elif tipo == 1:
                salida[clave] = cadena()
            elif tipo == 2:
                salida[clave] = int.from_bytes(d[i:i + 4], "little")
                i += 4
            elif tipo == 7:
                salida[clave] = int.from_bytes(d[i:i + 8], "little")
                i += 8
            else:
                raise ValueError(f"tipo desconocido {tipo}")

    return list(mapa().get("shortcuts", {}).values())


def juegos_no_steam(casa):
    """Accesos directos añadidos a Steam a mano, como un mod con su propio lanzador."""
    raices, _ = bibliotecas(casa)
    salida, vistos = [], set()
    for r in raices:
        for f in sorted(r.glob("userdata/*/config/shortcuts.vdf")):
            try:
                atajos = lee_atajos(f)
            except (ValueError, IndexError, OSError):
                continue  # un archivo dañado no debe dejar el hub sin juegos
            for a in atajos:
                appid, nombre = a.get("appid"), a.get("AppName") or a.get("appname")
                if not appid or not nombre or a.get("IsHidden") or appid in vistos:
                    continue
                vistos.add(appid)
                def grid(sufijo):
                    return next((str(c) for ext in ("png", "jpg", "jpeg", "webp")
                                 if (c := f.parent / "grid" / f"{appid}{sufijo}.{ext}").is_file()), "")
                portada = grid("p")
                # Steam identifica los accesos directos con el appid en la parte alta y 0x02000000 en la baja
                salida.append({"nombre": nombre, "origen": "STEAM · EXTERNO", "caratula": portada, "icono": "",
                               # arte puesto a mano: si hay cabecera se usa tal cual (el hero puede traer ya el logo)
                               "fondo": grid("_hero"), "logo": "" if grid("") else grid("_logo"), "cabecera": grid(""),
                               "orden": ["steam", f"steam://rungameid/{(appid << 32) | 0x02000000}"]})
    return salida


def lee_desktop(f):
    d, dentro = {}, False
    for l in f.read_text(errors="replace").splitlines():
        if l.startswith("["):
            dentro = l.strip() == "[Desktop Entry]"
        elif dentro and "=" in l:
            k, v = l.split("=", 1)
            d.setdefault(k.strip(), v.strip())
    return d


def juegos_desktop(casa):
    carpetas = [Path("/usr/share/applications"), casa / ".local/share/applications",
                Path("/var/lib/flatpak/exports/share/applications"), casa / ".local/share/flatpak/exports/share/applications"]
    salida, vistos = [], set()
    for c in carpetas:
        if not c.is_dir():
            continue
        for f in sorted(c.glob("*.desktop")):
            ident = f.stem
            if ident in vistos or ident.lower() in LANZADORES:
                continue
            d = lee_desktop(f)
            if "Game" not in d.get("Categories", "").split(";") or d.get("Type") != "Application":
                continue
            if d.get("NoDisplay") == "true" or d.get("Hidden") == "true" or "rungameid" in d.get("Exec", ""):
                continue
            if d.get("X-NeonHub-Ocultar") == "true":   # en el menú de aplicaciones sí, en el carrusel no
                continue
            vistos.add(ident)
            salida.append({"nombre": d.get("Name[es]") or d.get("Name") or ident, "origen": "APLICACIÓN", "caratula": "",
                           "icono": d.get("Icon", ""), "orden": ["kstart", "--application", ident]})
    return salida


def pantalla_principal():
    """Conector de la pantalla principal de KDE; vacío si no se puede saber."""
    try:
        salida = subprocess.run(["kscreen-doctor", "-j"], capture_output=True, text=True, timeout=5).stdout
        activas = [s for s in json.loads(salida)["outputs"] if s.get("enabled")]
        return min(activas, key=lambda s: s["priority"])["name"]
    except (OSError, subprocess.SubprocessError, ValueError, KeyError):
        return ""


def lanza(orden):
    subprocess.Popen(orden, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


def elegida(linea, juegos):
    """Convierte lo que dice el carrusel en una orden. Solo acepta índices de la lista propia."""
    m = re.search(r"NEONHUB:(\d+|STEAM)\s*$", linea)
    if not m:
        return None
    if m.group(1) == "STEAM":
        return ["steam"]
    i = int(m.group(1))
    return juegos[i]["orden"] if 0 <= i < len(juegos) else None


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--listar", action="store_true")
    a.add_argument("--raiz")
    o = a.parse_args()
    casa = Path(o.raiz) if o.raiz else Path.home()
    juegos = sorted(juegos_steam(casa) + juegos_no_steam(casa) + juegos_desktop(casa), key=lambda j: j["nombre"].lower())
    if o.listar:
        print(json.dumps(juegos, ensure_ascii=False, indent=1))
        return
    tmp = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
    cerrojo = open(tmp / "neon-hub.lock", "w")
    try:
        fcntl.flock(cerrojo, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return  # ya está abierto
    datos = tmp / "neon-hub.json"
    datos.write_text(json.dumps(juegos, ensure_ascii=False))
    qml = Path(__file__).resolve().parent.parent / "ui" / "Hub.qml"
    env = dict(os.environ, QML_XHR_ALLOW_FILE_READ="1", QT_FORCE_STDERR_LOGGING="1")
    p = subprocess.Popen(["qml6", str(qml), "--", str(datos), pantalla_principal()], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    orden = None
    for linea in p.stderr:
        orden = elegida(linea, juegos) or orden
    p.wait()
    if orden:
        lanza(orden)


if __name__ == "__main__":
    main()

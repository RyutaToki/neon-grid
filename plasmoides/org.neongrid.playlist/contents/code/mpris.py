#!/usr/bin/env python3
"""Puente MPRIS: elige el reproductor activo y lo controla. Usa busctl, sin dependencias.
    mpris.py estado             -> JSON con el estado real ({} si no hay reproductor)
    mpris.py accion <bus> <Metodo>
    mpris.py aleatorio <bus> / repetir <bus>
    mpris.py saltar <bus> <track_id> <microsegundos>
    mpris.py ir <bus> <track_id>
"""
import json, subprocess, sys
OBJ = "/org/mpris/MediaPlayer2"
IF_P = "org.mpris.MediaPlayer2.Player"
IF_T = "org.mpris.MediaPlayer2.TrackList"
IF_R = "org.mpris.MediaPlayer2"


def bus(*args):
    r = subprocess.run(["busctl", "--user", "--json=short", "--timeout=1", *args], capture_output=True, text=True)
    if r.returncode != 0 or not r.stdout.strip():
        return None
    try:
        return json.loads(r.stdout)
    except ValueError:
        return None


def plano(v):
    """Quita la envoltura {type,data} que usa busctl para las variantes."""
    if isinstance(v, dict):
        if set(v) == {"type", "data"}:
            return plano(v["data"])
        return {k: plano(x) for k, x in v.items()}
    if isinstance(v, list):
        return [plano(x) for x in v]
    return v


def todas(nombre, interfaz):
    r = bus("call", nombre, OBJ, "org.freedesktop.DBus.Properties", "GetAll", "s", interfaz)
    if not r:
        return {}
    d = plano(r)
    return d[0] if isinstance(d, list) and d and isinstance(d[0], dict) else {}


def lista_reproductores():
    r = bus("call", "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "ListNames")
    if not r:
        return []
    return sorted(n for n in plano(r)[0] if n.startswith("org.mpris.MediaPlayer2."))


def unir(x):
    return ", ".join(x) if isinstance(x, list) else (x or "")


def pista(meta):
    return {
        "id": meta.get("mpris:trackid", ""),
        "titulo": meta.get("xesam:title", "") or "",
        "artista": unir(meta.get("xesam:artist", "")),
        "album": meta.get("xesam:album", "") or "",
        "duracion": int(meta.get("mpris:length", 0) or 0),
        "caratula": meta.get("mpris:artUrl", "") or "",
    }


def cola(nombre, actual):
    r = bus("get-property", nombre, OBJ, IF_T, "Tracks")
    if not r:
        return None
    ids = plano(r)
    if not isinstance(ids, list):
        return None
    if not ids:
        return []
    m = bus("call", nombre, OBJ, IF_T, "GetTracksMetadata", "ao", str(len(ids)), *ids)
    if not m:
        return None
    filas = plano(m)[0]
    return [dict(pista(f), actual=(f.get("mpris:trackid") == actual)) for f in filas]


def estado():
    candidatos = []
    for n in lista_reproductores():
        p = todas(n, IF_P)
        if p:
            candidatos.append((n, p))
    if not candidatos:
        return {}
    orden = {"Playing": 0, "Paused": 1}
    candidatos.sort(key=lambda c: orden.get(c[1].get("PlaybackStatus"), 2))
    n, p = candidatos[0]
    actual = pista(p.get("Metadata", {}) or {})
    return dict(
        actual,
        bus=n,
        reproductor=todas(n, IF_R).get("Identity", n.split(".")[-1]),
        estado=p.get("PlaybackStatus", "Stopped"),
        posicion=int(p.get("Position", 0) or 0),
        aleatorio=p.get("Shuffle"),
        repetir=p.get("LoopStatus"),
        puedeSig=bool(p.get("CanGoNext")),
        puedeAnt=bool(p.get("CanGoPrevious")),
        puedeSaltar=bool(p.get("CanSeek")),
        cola=cola(n, actual["id"]),
    )


def main():
    o = sys.argv[1] if len(sys.argv) > 1 else "estado"
    if o == "estado":
        print(json.dumps(estado(), ensure_ascii=False))
    elif o == "accion":
        bus("call", sys.argv[2], OBJ, IF_P, sys.argv[3])
    elif o == "aleatorio":
        v = plano(bus("get-property", sys.argv[2], OBJ, IF_P, "Shuffle") or {"data": False})
        subprocess.run(["busctl", "--user", "set-property", sys.argv[2], OBJ, IF_P, "Shuffle", "b", "false" if v else "true"])
    elif o == "repetir":
        v = plano(bus("get-property", sys.argv[2], OBJ, IF_P, "LoopStatus") or {"data": "None"})
        sig = {"None": "Playlist", "Playlist": "Track"}.get(v, "None")
        subprocess.run(["busctl", "--user", "set-property", sys.argv[2], OBJ, IF_P, "LoopStatus", "s", sig])
    elif o == "saltar":
        bus("call", sys.argv[2], OBJ, IF_P, "SetPosition", "ox", sys.argv[3], sys.argv[4])
    elif o == "ir":
        bus("call", sys.argv[2], OBJ, IF_T, "GoTo", "o", sys.argv[3])


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Menú de energía: muestra el diálogo y, solo si se elige algo, pide a KDE cerrar la sesión y apagar o reiniciar.
    energia.py           abre el diálogo
    energia.py --seco    igual, pero solo imprime la orden sin ejecutarla (para pruebas)
"""
import fcntl, json, os, re, subprocess, sys
from pathlib import Path

ORDENES = {
    "APAGAR": ["qdbus6", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logoutAndShutdown"],
    "REINICIAR": ["qdbus6", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logoutAndReboot"],
}


def elegida(linea):
    """Solo se acepta una palabra exacta de la lista; cualquier otra cosa no hace nada."""
    m = re.search(r"NEONENERGIA:(\w+)\s*$", linea)
    return ORDENES.get(m.group(1)) if m else None


def pantalla_principal():
    """Conector de la pantalla principal de KDE; vacío si no se puede saber."""
    try:
        salida = subprocess.run(["kscreen-doctor", "-j"], capture_output=True, text=True, timeout=5).stdout
        activas = [s for s in json.loads(salida)["outputs"] if s.get("enabled")]
        return min(activas, key=lambda s: s["priority"])["name"]
    except (OSError, subprocess.SubprocessError, ValueError, KeyError):
        return ""


def main():
    seco = "--seco" in sys.argv
    tmp = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp"))
    cerrojo = open(tmp / "neon-energia.lock", "w")
    try:
        fcntl.flock(cerrojo, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        return  # ya está abierto
    qml = Path(__file__).resolve().parent.parent / "ui" / "Energia.qml"
    env = dict(os.environ, QT_FORCE_STDERR_LOGGING="1")
    p = subprocess.Popen(["qml6", str(qml), "--", pantalla_principal()], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    orden = None
    for linea in p.stderr:
        orden = elegida(linea) or orden
    p.wait()
    if orden:
        if seco:
            print(" ".join(orden))
        else:
            subprocess.Popen(orden, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)


if __name__ == "__main__":
    main()

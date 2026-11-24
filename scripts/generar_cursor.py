#!/usr/bin/env python3
"""Genera el tema de cursor NeonGrid en ../cursor/NeonGrid. Necesita rsvg-convert y xcursorgen.
Además genera PASOS temas fijos NeonGrid-RGB-NN (el neón girado 360/PASOS grados cada uno) en ../cursor/rgb/;
el servicio neongrid-rgb los va aplicando con el reloj, sincronizados con el resto de ESTACIÓN.
(KWin no anima el tema animado de forma fiable, por eso RGB = False deja NeonGrid fijo.)
"""
import colorsys
import os
import shutil
import subprocess
import tempfile
from pathlib import Path

NEON, BASE, OSCURO, TENUE = "#FF1F26", "#0A0A0A", "#290A0B", "#3A3A3A"
TAMANOS = (24, 32, 48, 64, 96)
RGB = False
TAMANOS_RGB = (24, 32, 48)
SALIDA_RGB = Path(__file__).resolve().parent.parent / "cursor" / "rgb"
PERIODO_MS = 20000      # vuelta completa al arcoíris
PASOS = 36              # fotogramas por vuelta en los cursores fijos (10° de tono cada uno)
SALIDA = Path(__file__).resolve().parent.parent / "cursor" / "NeonGrid"

# Dardo: un vértice arriba y tres abajo que forman la «W» (izquierda, muesca central, derecha).
DARDO = "M16 3.5 L26.5 27 L16 21 L5.5 27 Z"
DARDO_ACENTO = "M16 9.5 L19.6 17.6 L16 15.8 L12.4 17.6 Z"
FORMA = f'stroke="{NEON}" stroke-width="1.9" stroke-linejoin="miter" stroke-miterlimit="6"'


def forma(d, relleno=BASE, extra=""):
    return f'<path d="{d}" fill="{relleno}" {FORMA} {extra}/>'


def flecha():
    # El acento interior es el mismo recurso que las diagonales de los paneles.
    # Inclinado como un cursor clásico: la punta queda arriba a la izquierda, en (3, 1).
    return (f'<g transform="translate(4 3) rotate(-35) translate(-16 -3.5)">{forma(DARDO)}'
            f'<path d="{DARDO_ACENTO}" fill="{NEON}"/></g>')


def linea(d, ancho=1.5):
    return f'<path d="{d}" fill="none" stroke="{NEON}" stroke-width="{ancho}" stroke-linecap="butt"/>'


def lleno(d):
    return f'<path d="{d}" fill="{NEON}"/>'


def insignia(simbolo, relleno=BASE):
    """Dardo base con un recuadro achaflanado en la esquina: el símbolo indica la función."""
    return flecha() + forma("M17.5 17.5 H27 L31 21.5 V31 H21.5 L17.5 27 Z", relleno) + simbolo


# Triángulos pequeños centrados en la insignia (centro 24.25, 24.25), para las flechas.
ARRIBA, ABAJO = "M24.25 19.8 L27.2 23.2 H21.3 Z", "M24.25 28.7 L27.2 25.3 H21.3 Z"
IZQUIERDA, DERECHA = "M19.8 24.25 L23.2 21.3 V27.2 Z", "M28.7 24.25 L25.3 21.3 V27.2 Z"


LUPA = ('<path d="M26.2 26.2 L29 29" stroke="#FF1F26" stroke-width="1.7"/>'
        '<path d="M23 19.6 A3.8 3.8 0 1 0 23.01 19.6 Z" fill="none" stroke="#FF1F26" stroke-width="1.4"/>')
HEX = "M16 3 L27.3 9.5 V22.5 L16 29 L4.7 22.5 V9.5 Z"


def giratorio(paso, total, escala=1.0, x=0.0, y=0.0):
    """Hexágono como el del logotipo con un tramo encendido que da la vuelta."""
    perimetro = 78.0
    tramo = perimetro * 0.34
    desplaza = -perimetro * paso / total
    return (f'<g transform="translate({x} {y}) scale({escala})">'
            f'<path d="{HEX}" fill="{BASE}" stroke="{TENUE}" stroke-width="4.4" stroke-linejoin="miter"/>'
            f'<path d="{HEX}" fill="none" stroke="{NEON}" stroke-width="4.4" stroke-linejoin="miter" '
            f'stroke-dasharray="{tramo} {perimetro - tramo}" stroke-dashoffset="{desplaza}"/></g>')


# Todos comparten el dardo y hacen clic con la punta, en (3, 1).
PUNTA = (3, 1)
# nombre: (contenido, [nombres equivalentes])
CURSORES = {
    "default": (flecha(), "left_ptr arrow top_left_arrow right_ptr center_ptr dnd-none"),
    # Dardo macizo: se distingue de un vistazo al pasar por algo que se puede pulsar.
    "pointer": (f'<g transform="translate(4 3) rotate(-35) translate(-16 -3.5)">{forma(DARDO, NEON)}</g>',
                "hand1 hand2 pointing_hand"),
    "text": (insignia(linea("M21.5 20.3 H27 M24.25 20.3 V28.2 M21.5 28.2 H27")), "ibeam xterm"),
    "vertical-text": (insignia(linea("M20.3 21.5 V27 M20.3 24.25 H28.2 M28.2 21.5 V27")), ""),
    "crosshair": (insignia(linea("M24.25 19.8 V22.8 M24.25 25.7 V28.7 M19.8 24.25 H22.8 M25.7 24.25 H28.7")),
                  "cross tcross plus cell color-picker pencil draft"),
    "not-allowed": (insignia(linea("M20.8 27.7 L27.7 20.8", 1.9)),
                    "forbidden crossed_circle no-drop dnd-no-drop circle pirate x-cursor wayland-cursor"),
    "help": (insignia(linea("M21.7 21.8 V20.3 H26.8 V24 H24.25 V25.8") + lleno("M23.4 26.9 H25.1 V28.6 H23.4 Z")),
             "question_arrow left_ptr_help whats_this"),
    "copy": (insignia(linea("M24.25 20 V28.5 M20 24.25 H28.5", 1.8)), "dnd-copy"),
    "alias": (insignia(linea("M21 27.5 L27 21.5 M22.8 21 H27.5 V25.7", 1.5)), "link"),
    "context-menu": (insignia(linea("M20.8 21 H27.7 M20.8 24.25 H27.7 M20.8 27.5 H27.7", 1.3)), ""),
    "grab": (insignia(linea("M21.3 28 V21.3 M24.25 28 V20 M27.2 28 V21.3", 1.5)), "openhand"),
    "grabbing": (insignia(f'<path d="M21.3 27.5 V22.8 M24.25 27.5 V22.8 M27.2 27.5 V22.8" fill="none" stroke="{BASE}" stroke-width="1.5"/>', NEON),
                 "closedhand dnd-move"),
    "move": (insignia(lleno(ARRIBA + ABAJO + IZQUIERDA + DERECHA)), "all-scroll fleur size_all"),
    "ns-resize": (insignia(lleno(ARRIBA + ABAJO)),
                  "n-resize s-resize size-ver size_ver v_double_arrow sb_v_double_arrow top_side bottom_side up-arrow down-arrow"),
    "ew-resize": (insignia(lleno(IZQUIERDA + DERECHA)),
                  "e-resize w-resize size-hor size_hor h_double_arrow sb_h_double_arrow left_side right_side left-arrow right-arrow"),
    "nwse-resize": (insignia(lleno("M20 20 H24.4 L20 24.4 Z M28.5 28.5 H24.1 L28.5 24.1 Z") + linea("M21.5 21.5 L27 27", 1.3)),
                    "nw-resize se-resize size-fdiag size_fdiag top_left_corner bottom_right_corner"),
    "nesw-resize": (insignia(lleno("M28.5 20 H24.1 L28.5 24.4 Z M20 28.5 H24.4 L20 24.1 Z") + linea("M27 21.5 L21.5 27", 1.3)),
                    "ne-resize sw-resize size-bdiag size_bdiag top_right_corner bottom_left_corner"),
    "col-resize": (insignia(lleno(IZQUIERDA + DERECHA) + linea("M24.25 19.6 V28.9", 1.2)), "split_h"),
    "row-resize": (insignia(lleno(ARRIBA + ABAJO) + linea("M19.6 24.25 H28.9", 1.2)), "split_v"),
    "zoom-in": (insignia(LUPA + linea("M23 21.7 V25.3 M21.2 23.5 H24.8", 1.0)), ""),
    "zoom-out": (insignia(LUPA + linea("M21.2 23.5 H24.8", 1.0)), ""),
}
# La espera ocupa la insignia entera; la espera total lleva además el dardo macizo.
ANIMADOS = {
    "wait": (lambda p, t: f'<g transform="translate(4 3) rotate(-35) translate(-16 -3.5)">{forma(DARDO, NEON)}</g>'
             + giratorio(p, t, 0.46, 16.8, 16.8), "watch"),
    "progress": (lambda p, t: flecha() + giratorio(p, t, 0.46, 16.8, 16.8), "half-busy left_ptr_watch"),
}


def _hex(h, s, v):
    return "#%02X%02X%02X" % tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h % 1, s, v))


def _hsv(c):
    return colorsys.rgb_to_hsv(*(int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)))


def arcoiris(contenido, tono):
    """Cambia el neón y su versión oscura por el mismo tono girado, conservando saturación y brillo."""
    _, sn, vn = _hsv(NEON)
    _, so, vo = _hsv(OSCURO)
    return contenido.replace(NEON, _hex(tono, sn, vn)).replace(OSCURO, _hex(tono, so, vo))


def svg(contenido):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">{contenido}</svg>'


def compilar(nombre, cuadros, hx, hy, retardo, tmp, salida=None, tamanos=TAMANOS):
    """cuadros: lista de contenidos SVG, uno por imagen de la animación."""
    salida = salida or SALIDA
    lineas = []
    for i, contenido in enumerate(cuadros):
        origen = tmp / f"{nombre}-{i}.svg"
        origen.write_text(svg(contenido))
        for tam in tamanos:
            png = tmp / f"{nombre}-{i}-{tam}.png"
            subprocess.run(["rsvg-convert", "-w", str(tam), "-h", str(tam), "-o", png, origen], check=True)
            k = tam / 32
            linea = f"{tam} {round(hx * k)} {round(hy * k)} {png}"
            lineas.append(linea + (f" {retardo}" if len(cuadros) > 1 else ""))
    conf = tmp / f"{nombre}.conf"
    conf.write_text("\n".join(lineas) + "\n")
    subprocess.run(["xcursorgen", conf, salida / "cursors" / nombre], check=True)


def enlazar(destino, nombres, salida=None):
    salida = salida or SALIDA
    for n in nombres.split():
        enlace = salida / "cursors" / n
        if not enlace.exists():
            enlace.symlink_to(destino)


def alias_de_breeze(salida=None):
    """Los programas también piden cursores por hash; se reutilizan los equivalentes de Breeze."""
    salida = salida or SALIDA
    breeze = Path("/usr/share/icons/breeze_cursors/cursors")
    if not breeze.is_dir():
        return
    propios = salida / "cursors"
    grupos = {}
    for f in breeze.iterdir():
        grupos.setdefault(os.path.realpath(f), []).append(f.name)
    for nombres in grupos.values():
        conocido = next((n for n in nombres if (propios / n).exists()), None)
        if conocido:
            enlazar(os.path.basename(os.path.realpath(propios / conocido)), " ".join(nombres), salida)
    faltan = sorted(f.name for f in breeze.iterdir() if not (propios / f.name).exists())
    if faltan and salida == SALIDA:
        print("Sin forma propia (se heredan de Breeze):", " ".join(faltan))


def temas_rgb():
    """PASOS temas fijos, uno por tono; los cursores de espera conservan su giro."""
    if SALIDA_RGB.exists():
        shutil.rmtree(SALIDA_RGB)
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        for i in range(PASOS):
            tono = i / PASOS
            sal = SALIDA_RGB / f"NeonGrid-RGB-{i:02d}"
            (sal / "cursors").mkdir(parents=True)
            (sal / "index.theme").write_text(
                f"[Icon Theme]\nName=NeonGrid RGB {i:02d}\nComment=Cursor de ESTACIÓN (paso {i} del ciclo RGB)\nInherits=breeze_cursors\n")
            for nombre, (contenido, equivalentes) in CURSORES.items():
                compilar(nombre, [arcoiris(contenido, tono)], *PUNTA, 0, tmp, sal, TAMANOS_RGB)
                enlazar(nombre, equivalentes, sal)
            for nombre, (dibujo, equivalentes) in ANIMADOS.items():
                total = 12
                compilar(nombre, [arcoiris(dibujo(p, total), tono) for p in range(total)], *PUNTA, 70, tmp, sal, TAMANOS_RGB)
                enlazar(nombre, equivalentes, sal)
            alias_de_breeze(sal)


def main():
    if SALIDA.exists():
        shutil.rmtree(SALIDA)
    (SALIDA / "cursors").mkdir(parents=True)
    (SALIDA / "index.theme").write_text(
        "[Icon Theme]\nName=NeonGrid\nComment=Cursor del escritorio ESTACIÓN\nInherits=breeze_cursors\n")
    with tempfile.TemporaryDirectory() as t:
        tmp = Path(t)
        for nombre, (contenido, equivalentes) in CURSORES.items():
            if RGB:
                compilar(nombre, [arcoiris(contenido, i / PASOS) for i in range(PASOS)], *PUNTA, PERIODO_MS // PASOS, tmp)
            else:
                compilar(nombre, [contenido], *PUNTA, 0, tmp)
            enlazar(nombre, equivalentes)
        for nombre, (dibujo, equivalentes) in ANIMADOS.items():
            total = 12
            if RGB:
                # el hexágono gira cada 70 ms; el color da la vuelta en 6 giros (5 s)
                n = total * 6
                compilar(nombre, [arcoiris(dibujo(p % total, total), p / n) for p in range(n)], *PUNTA, 70, tmp)
            else:
                compilar(nombre, [dibujo(p, total) for p in range(total)], *PUNTA, 70, tmp)
            enlazar(nombre, equivalentes)
    alias_de_breeze()
    temas_rgb()
    print("Generado en", SALIDA, "con", len(list((SALIDA / "cursors").iterdir())), "nombres")


if __name__ == "__main__":
    main()

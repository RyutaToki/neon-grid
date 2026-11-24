#!/usr/bin/env python3
"""Pone una imagen como fondo del diseño y adapta toda la paleta a sus colores.
    aplicar_fondo.py IMAGEN            copia el fondo a assets/ y cambia los colores de los archivos del proyecto
    aplicar_fondo.py IMAGEN --mostrar  solo imprime la paleta, sin cambiar nada
Después hay que volver a aplicar el diseño con los scripts de fase (instalar.sh ya lo hace).
"""
import colorsys, json, pathlib, re, subprocess, sys

R = pathlib.Path(__file__).resolve().parent.parent
ARCHIVOS = ["esquemas/NeonGrid.colors", "scripts/generar_temas.py", "plasmoides/_comun/Pal.js", "plasmoides/_comun/Brillo.qml",
            "konsole/NeonGrid.colorscheme", "konsole/NeonGrid.profile", "fish/fish_prompt.fish", "fastfetch/config.jsonc"]


def hls(h):
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return colorsys.rgb_to_hls(r, g, b)


def hexa(h, l, s):
    return "".join("%02X" % round(max(0, min(1, c)) * 255) for c in colorsys.hls_to_rgb(h % 1, l, s))


def luz(h):
    v = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    v = [c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4 for c in v]
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]


def contraste(a, b):
    x, y = sorted((luz(a), luz(b)), reverse=True)
    return (x + 0.05) / (y + 0.05)


def dist_tono(a, b):
    d = abs(a - b) % 1
    return min(d, 1 - d)


def histograma(img):
    r = subprocess.run(["magick", str(img), "-alpha", "off", "-resize", "480x480>", "+dither", "-colors", "32", "-format", "%c", "histogram:info:-"],
                       capture_output=True, text=True, check=True).stdout
    salida = []
    for m in re.finditer(r"^\s*(\d+):.*?#([0-9A-Fa-f]{6})", r, re.M):
        salida.append((int(m.group(1)), m.group(2).upper()))
    if not salida:
        raise SystemExit("No he podido leer los colores de la imagen.")
    return salida


def calcula(img):
    colores = histograma(img)
    total = sum(n for n, _ in colores)
    datos = [(n / total, *hls(c)) for n, c in colores]   # peso, tono, luz, saturación

    # Base: el tono oscuro que más ocupa. La interfaz siempre es oscura, aunque el fondo sea claro.
    oscuros = [d for d in datos if d[2] < 0.25] or datos
    _, h_b, _, s_b = max(oscuros, key=lambda d: d[0])
    base = hexa(h_b, 0.04, min(s_b, 1.0) if s_b > 0.05 else 0)

    # Acento: el color más vivo que tenga cierta presencia.
    vivos = [d for d in datos if 0.2 < d[2] < 0.85 and d[3] > 0.35]
    if vivos:
        _, h_a, _, _ = max(vivos, key=lambda d: (d[0] ** 0.5) * d[3] * (1 - abs(d[2] - 0.5)))
    else:
        h_a = h_b if s_b > 0.15 else 0.51   # imagen sin color: tono del fondo o cian
    l_a = 0.56
    neon = hexa(h_a, l_a, 1.0)
    while contraste(neon, base) < 5 and l_a < 0.8:
        l_a += 0.02
        neon = hexa(h_a, l_a, 1.0)

    # Secundario: otro tono de la imagen, separado del acento y más apagado.
    otros = [d for d in datos if dist_tono(d[1], h_a) > 0.11 and d[3] > 0.1 and d[2] > 0.15]
    h_m = max(otros, key=lambda d: (d[0] ** 0.5) * d[3])[1] if otros else (h_a + 0.09)

    a = hls(neon)
    amarillo = 0.11
    return {
        "neon": neon, "medio": hexa(h_m, 0.47, 0.3), "oscuro": hexa(a[0], 0.1, 0.62), "panel": hexa(h_b, 0.06, min(s_b, 0.6)),
        "base": base, "linea": hexa(h_m, 0.18, 0.42), "texto": hexa(h_b, 0.96, 0.25), "texto2": hexa(h_b, 0.77, 0.2),
        "apagado": hexa(h_b, 0.57, 0.15), "anclado": hexa(h_b, 0.43, 0.24), "magenta": hexa(a[0] + 0.08, 0.47, 0.78),
        # Las alertas deben distinguirse del acento: ámbar, salvo que el acento ya sea de ese tono.
        "alerta": "FFB020" if dist_tono(a[0], amarillo) > 0.08 else "FF3B5C",
        "claro": hexa(h_m, 0.66, 0.45), "claro2": hexa(h_m, 0.76, 0.5),
    }


def aplica(nueva):
    fp = R / "esquemas/paleta.json"
    vieja = json.loads(fp.read_text())
    rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
    patrones = []
    for k, a in vieja.items():
        b = nueva[k]
        ra, rb = rgb(a), rgb(b)
        patrones.append((re.compile(a, re.I), b))
        patrones.append((re.compile(r"(?<![\d.,])%d,%d,%d(?![\d.,])" % ra), "%d,%d,%d" % rb))
        patrones.append((re.compile(r"38;2;%d;%d;%d" % ra), "38;2;%d;%d;%d" % rb))
    for rel in ARCHIVOS:
        f = R / rel
        s = f.read_text()
        fichas = {}
        for i, (p, b) in enumerate(patrones):      # en dos pasos para no encadenar sustituciones
            t = f"\0{i}\0"
            fichas[t] = b
            s = p.sub(t, s)
        for t, b in fichas.items():
            s = s.replace(t, b)
        if rel.endswith("generar_temas.py"):       # versión nueva para que Plasma no use el tema en caché
            s = re.sub(r'"Version": "1\.(\d+)"', lambda m: '"Version": "1.%d"' % (int(m.group(1)) + 1), s)
        f.write_text(s)
    fp.write_text(json.dumps(nueva, indent=1) + "\n")


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    img = pathlib.Path(sys.argv[1]).expanduser()
    if not img.is_file():
        raise SystemExit(f"No encuentro la imagen: {img}")
    nueva = calcula(img)
    print(json.dumps(nueva, indent=1))
    if "--mostrar" in sys.argv:
        return
    destino = R / "assets/fondo.png"
    subprocess.run(["magick", str(img), "-alpha", "off", str(destino) + ".tmp.png"], check=True)
    pathlib.Path(str(destino) + ".tmp.png").replace(destino)
    aplica(nueva)
    print("Fondo y colores actualizados en el proyecto.")


if __name__ == "__main__":
    main()

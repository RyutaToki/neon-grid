#!/usr/bin/env python3
"""Genera la decoración Aurorae y el tema de Plasma NeonGrid dentro de ~/neon-grid."""
import pathlib, shutil
R = pathlib.Path(__file__).resolve().parent.parent
CY, MID, DARK, PANEL, LINE, TXT, DIM = "#FF1F26", "#8C8C8C", "#290A0B", "#0F0F0F", "#2E2E2E", "#C8C8C8", "#6E6E6E"

def svg(w, h, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n{body}\n</svg>\n'

# ---------- Decoración Aurorae ----------
A = R / "decoracion" / "NeonGrid"
if A.exists(): shutil.rmtree(A)
A.mkdir(parents=True)
TITLE, TAB = 34, 50   # alto de barra; ancho de la pestaña cian con el icono

def frame(prefix, border, tab_fill, y):
    """Marco de ventana: pestaña fija a la izquierda de la barra y borde de 1 px."""
    o = []
    g = lambda i, x, w, h, inner: o.append(f'<g id="{prefix}-{i}" transform="translate({x},{y})">{inner}<rect width="{w}" height="{h}" fill="none"/></g>')
    d = 14
    g("topleft", 0, TAB, TITLE,
      f'<rect width="{TAB}" height="{TITLE}" fill="{PANEL}"/>'
      f'<path d="M0 0H{TAB}L{TAB-d} {TITLE}H0Z" fill="{tab_fill}"/>'
      f'<rect width="1" height="{TITLE}" fill="{border}"/><rect width="{TAB}" height="1" fill="{border}"/>')
    g("top", 70, 10, TITLE, f'<rect width="10" height="{TITLE}" fill="{PANEL}"/><rect width="10" height="1" fill="{border}"/><rect y="{TITLE-1}" width="10" height="1" fill="{LINE}"/>')
    g("topright", 90, 1, TITLE, f'<rect width="1" height="{TITLE}" fill="{border}"/>')
    g("left", 100, TAB, 10, f'<rect width="{TAB}" height="10" fill="{PANEL}"/><rect width="1" height="10" fill="{border}"/>')
    g("center", 170, 10, 10, f'<rect width="10" height="10" fill="{PANEL}"/>')
    g("right", 190, 1, 10, f'<rect width="1" height="10" fill="{border}"/>')
    g("bottomleft", 200, TAB, 1, f'<rect width="{TAB}" height="1" fill="{border}"/>')
    g("bottom", 270, 10, 1, f'<rect width="10" height="1" fill="{border}"/>')
    g("bottomright", 290, 1, 1, f'<rect width="1" height="1" fill="{border}"/>')
    return "\n".join(o)

(A / "decoration.svg").write_text(svg(320, 120, frame("decoration", CY, CY, 0) + "\n" + frame("decoration-inactive", LINE, MID, 60)))

ICONS = {
 "close": '<path d="M20 20L44 44M44 20L20 44" fill="none" stroke="{c}" stroke-width="3"/>',
 "minimize": '<path d="M20 42H44" fill="none" stroke="{c}" stroke-width="3"/>',
 "maximize": '<path d="M20 20H44V44H20Z" fill="none" stroke="{c}" stroke-width="3"/>',
 "restore": '<path d="M26 26V18H46V38H38M18 26H38V46H18Z" fill="none" stroke="{c}" stroke-width="3"/>',
 "alldesktops": '<path d="M32 20V44M20 32H44" fill="none" stroke="{c}" stroke-width="3"/>',
 "keepabove": '<path d="M20 40L32 26L44 40" fill="none" stroke="{c}" stroke-width="3"/>',
 "keepbelow": '<path d="M20 26L32 40L44 26" fill="none" stroke="{c}" stroke-width="3"/>',
 "shade": '<path d="M20 26H44M20 38H44" fill="none" stroke="{c}" stroke-width="3"/>',
 "help": '<path d="M24 26Q24 18 32 18T40 26Q40 32 32 34V38M32 44V47" fill="none" stroke="{c}" stroke-width="3"/>',
}
STATES = [("active", TXT, None), ("hover", CY, DARK), ("pressed", "#0A0A0A", CY), ("inactive", DIM, None), ("deactivated", LINE, None)]
for name, body in ICONS.items():
    out = []
    for i, (st, col, bg) in enumerate(STATES):
        b = f'<rect width="64" height="64" fill="{bg}"/>' if bg else '<rect width="64" height="64" fill="none"/>'
        out.append(f'<g id="{st}-center" transform="translate({i*70},0)">{b}{body.format(c=col)}</g>')
    (A / f"{name}.svg").write_text(svg(350, 64, "\n".join(out)))

(A / "NeonGridrc").write_text(f"""[General]
ActiveTextColor=255,31,38
InactiveTextColor=154,154,154
TitleAlignment=Left
TitleVerticalAlignment=Center
Animation=0
UseTextShadow=false
Shadow=false
HaloActive=false
HaloInactive=false
DecorationPosition=0

[Layout]
BorderLeft=1
BorderRight=1
BorderBottom=1
TitleEdgeTop=0
TitleEdgeBottom=0
TitleEdgeLeft=6
TitleEdgeRight=4
TitleBorderLeft=26
TitleBorderRight=8
TitleHeight={TITLE}
ButtonWidth=28
ButtonHeight=28
ButtonSpacing=2
ButtonMarginTop=3
ExplicitButtonSpacer=8
PaddingLeft=0
PaddingRight=0
PaddingTop=0
PaddingBottom=0
""")
(A / "metadata.desktop").write_text("""[Desktop Entry]
Name=NeonGrid
Comment=Barra plana con pestaña cian
X-KDE-PluginInfo-Author=neon-grid
X-KDE-PluginInfo-Name=NeonGrid
X-KDE-PluginInfo-Version=1.0
X-KDE-PluginInfo-License=GPL
""")

# ---------- Tema de Plasma ----------
T = R / "tema-plasma" / "NeonGrid"
if T.exists(): shutil.rmtree(T)
(T / "widgets").mkdir(parents=True); (T / "dialogs").mkdir()
shutil.copy(R / "esquemas" / "NeonGrid.colors", T / "colors")
(T / "metadata.json").write_text("""{
  "KPlugin": {"Id": "NeonGrid", "Name": "NeonGrid", "Description": "Tema del escritorio ESTACIÓN",
              "Version": "1.4", "License": "GPL", "Authors": [{"Name": "neon-grid"}]},
  "X-Plasma-API": "5.0"
}
""")
(T / "plasmarc").write_text("[ContrastEffect]\nenabled=false\n\n[BlurBehindEffect]\nenabled=true\n\n[AdaptiveTransparency]\nenabled=false\n")

def box(fill, stroke, c=0, op=1.0, m=None):
    """Marco de 9 piezas con chaflán c en las esquinas sup-izq e inf-der."""
    size = max(c, 1) if stroke else 1
    s = size
    f = f'fill="{fill}" fill-opacity="{op}"' if fill else 'fill="none"'
    l = f'fill="{stroke}"' if stroke else 'fill="none"'
    n = 10
    pos = {"topleft":(0,0,s,s),"top":(20,0,n,s),"topright":(40,0,s,s),"left":(0,20,s,n),"center":(20,20,n,n),"right":(40,20,s,n),
           "bottomleft":(0,40,s,s),"bottom":(20,40,n,s),"bottomright":(40,40,s,s)}
    out = []
    for k,(x,y,w,h) in pos.items():
        inner = f'<rect width="{w}" height="{h}" {f}/>'
        if stroke:
            if k=="top": inner += f'<rect width="{w}" height="1" {l}/>'
            if k=="bottom": inner += f'<rect y="{h-1}" width="{w}" height="1" {l}/>'
            if k=="left": inner += f'<rect width="1" height="{h}" {l}/>'
            if k=="right": inner += f'<rect x="{w-1}" width="1" height="{h}" {l}/>'
            if k=="topleft":
                inner = (f'<path d="M{s} 0V{s}H0Z" {f}/><path d="M0 {s}L{s} 0" stroke="{stroke}" fill="none"/>') if c else inner + f'<rect width="1" height="1" {l}/>'
            if k=="bottomright":
                inner = (f'<path d="M0 0H{s}L0 {s}Z" {f}/><path d="M{s} 0L0 {s}" stroke="{stroke}" fill="none"/>') if c else inner + f'<rect width="1" height="1" {l}/>'
            if k=="topright": inner += f'<rect width="{w}" height="1" {l}/><rect x="{w-1}" width="1" height="{h}" {l}/>'
            if k=="bottomleft": inner += f'<rect y="{h-1}" width="{w}" height="1" {l}/><rect width="1" height="{h}" {l}/>'
        out.append(f'<g id="{k}" transform="translate({x},{y})">{inner}</g>')
    if m is not None:
        for side in ("left","right","top","bottom"):
            out.append(f'<rect id="hint-{side}-margin" x="60" y="0" width="{m}" height="{m}" fill="none"/>')
    return svg(60, 60, "\n".join(out))

# Barra superior (modo translúcido): fondo con desenfoque.
# Dock (modo «opaco» del panel, que usa solid/): sin fondo y sin desenfoque.
for sub, panel in (("", box(PANEL, None, op=0.5, m=0)), ("translucent/", box(PANEL, None, op=0.5, m=0)),
                   ("opaque/", box(PANEL, None, op=0.85, m=0)), ("solid/", box("#000000", None, op=0.0, m=0))):
    (T / sub / "widgets").mkdir(parents=True, exist_ok=True)
    (T / sub / "widgets" / "panel-background.svg").write_text(panel)
# Menús y notificaciones emergentes: chaflán y borde carmesí, también en las variantes que usa Plasma.
dlg = box(PANEL, CY, c=14, op=0.97, m=12)
for sub in ("", "solid/", "opaque/", "translucent/"):
    (T / sub / "dialogs").mkdir(parents=True, exist_ok=True)
    (T / sub / "dialogs" / "background.svg").write_text(dlg)
(T / "widgets" / "tooltip.svg").write_text(box(PANEL, CY, op=0.97, m=8))
(T / "solid" / "widgets" / "tooltip.svg").write_text(box(PANEL, CY, op=0.97, m=8))
(T / "widgets" / "background.svg").write_text(box(PANEL, MID, c=14, op=0.85, m=12))
(T / "widgets" / "translucentbackground.svg").write_text(box(PANEL, MID, c=14, op=0.85, m=12))
print("generado en", A, "y", T)

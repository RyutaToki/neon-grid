#!/usr/bin/env bash
# Fase 1: colores, decoración, tema de Plasma, fuentes, iconos, fondo hueco.
set -eu
R="$(cd "$(dirname "$0")/.." && pwd)"
python3 "$R/scripts/generar_temas.py"
mkdir -p ~/.local/share/color-schemes ~/.local/share/aurorae/themes ~/.local/share/plasma/desktoptheme
cp "$R/esquemas/NeonGrid.colors" ~/.local/share/color-schemes/
rm -rf ~/.local/share/aurorae/themes/NeonGrid ~/.local/share/plasma/desktoptheme/NeonGrid
cp -r "$R/decoracion/NeonGrid" ~/.local/share/aurorae/themes/
# Decoración QML con el borde de la ventana activa en RGB (la Aurorae NeonGrid queda instalada como alternativa fija)
mkdir -p ~/.local/share/kwin/decorations
rm -rf ~/.local/share/kwin/decorations/kwin4_decoration_qml_neongrid
cp -r "$R/decoracion/kwin4_decoration_qml_neongrid" ~/.local/share/kwin/decorations/
cp -r "$R/tema-plasma/NeonGrid" ~/.local/share/plasma/desktoptheme/

plasma-apply-colorscheme BreezeDark >/dev/null 2>&1 || true
plasma-apply-colorscheme NeonGrid
plasma-apply-desktoptheme NeonGrid
kwriteconfig6 --file kdeglobals --group Icons --key Theme breeze-dark

kwriteconfig6 --file kdeglobals --group General --key font "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kwriteconfig6 --file kdeglobals --group General --key menuFont "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kwriteconfig6 --file kdeglobals --group General --key toolBarFont "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kwriteconfig6 --file kdeglobals --group General --key smallestReadableFont "Inter,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kwriteconfig6 --file kdeglobals --group General --key fixed "JetBrains Mono,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kwriteconfig6 --file kdeglobals --group WM --key activeFont "JetBrains Mono,10,-1,5,700,0,0,0,0,0,1,0,0,0,0,1"

kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme kwin4_decoration_qml_neongrid
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft M
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight IAX
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key BorderSize Normal
qdbus6 org.kde.KWin /KWin reconfigure

# Fondo: se cambia con clic derecho > Configurar el escritorio y el fondo.
FONDO="${FONDO:-$R/assets/fondo.png}"
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
desktops().forEach(function(d){ d.wallpaperPlugin='org.kde.image'; d.currentConfigGroup=['Wallpaper','org.kde.image','General']; d.writeConfig('Image','file://$FONDO'); d.writeConfig('FillMode',2); d.reloadConfig(); });"

# Transparencia de Archivos, Editor y Ajustes (reglas de KWin). Se quitan en Preferencias > Reglas de ventanas.
python3 "$R/scripts/reglas_ventanas.py"
qdbus6 org.kde.KWin /KWin reconfigure

# Cursor del diseño (generado con scripts/generar_cursor.py)
R_CURSOR="$(cd "$(dirname "$0")/.." && pwd)/cursor/NeonGrid"
mkdir -p ~/.local/share/icons ~/.icons && rm -rf ~/.local/share/icons/NeonGrid && cp -a "$R_CURSOR" ~/.local/share/icons/NeonGrid
ln -sfn ~/.local/share/icons/NeonGrid ~/.icons/NeonGrid  # Plasma solo lista los cursores de ~/.icons
# Temas fijos del ciclo RGB del puntero (los va aplicando el servicio neongrid-rgb)
for t in "$R_CURSOR"/../rgb/NeonGrid-RGB-*; do rm -rf ~/.local/share/icons/"$(basename "$t")"; cp -a "$t" ~/.local/share/icons/; done
kwriteconfig6 --file kcminputrc --group Mouse --key cursorSize 24
gsettings set org.gnome.desktop.interface cursor-size 24 2>/dev/null || true
plasma-apply-cursortheme NeonGrid >/dev/null || echo "   No se pudo aplicar el cursor; elígelo en Preferencias"

# Fondo animado: la imagen con la lluvia de números rojos detrás.
FONDO="$FONDO" bash "$R/scripts/fondo_matrix.sh"

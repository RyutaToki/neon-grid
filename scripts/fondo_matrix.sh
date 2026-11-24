#!/usr/bin/env bash
# Instala el fondo animado y lo aplica a todos los escritorios, con la imagen indicada.
set -eu
R="$(cd "$(dirname "$0")/.." && pwd)"
FONDO="${FONDO:-$R/assets/fondo.png}"
P="$R/fondo-matrix/org.neongrid.matrix"
if kpackagetool6 -t Plasma/Wallpaper -s org.neongrid.matrix >/dev/null 2>&1; then
  kpackagetool6 -t Plasma/Wallpaper -u "$P" >/dev/null
else
  kpackagetool6 -t Plasma/Wallpaper -i "$P" >/dev/null
fi
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
desktops().forEach(function(d){ d.wallpaperPlugin='org.neongrid.matrix'; d.currentConfigGroup=['Wallpaper','org.neongrid.matrix','General']; d.writeConfig('Image','file://$FONDO'); d.reloadConfig(); });"

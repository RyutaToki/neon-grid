#!/usr/bin/env bash
# Copia los componentes comunes en cada widget y los instala/actualiza.
set -eu
R="$(cd "$(dirname "$0")/.." && pwd)"
for p in "$R"/plasmoides/org.neongrid.*; do
  rm -rf "$p/contents/ui/comun"; cp -r "$R/plasmoides/_comun" "$p/contents/ui/comun"
  id=$(basename "$p")
  if kpackagetool6 -t Plasma/Applet -s "$id" >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet -u "$p" >/dev/null
  else
    kpackagetool6 -t Plasma/Applet -i "$p" >/dev/null
  fi
  echo "instalado $id"
done

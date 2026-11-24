#!/usr/bin/env bash
# Deshace scripts/login_aplicar.sh. Se ejecuta con sudo.
set -eu
[ "$(id -u)" = 0 ] || { echo "Ejecútalo con sudo."; exit 1; }
H=/var/lib/plasmalogin
C=/etc/plasmalogin.conf
if [ -e "$C.antes-estacion" ]; then mv "$C.antes-estacion" "$C"; fi
rm -rf /usr/share/wallpapers/estacion "$H/.local/share/plasma/desktoptheme/NeonGrid" "$H/.local/share/color-schemes/NeonGrid.colors"
for f in kdeglobals plasmarc kcminputrc; do
  rm -f "$H/.config/$f"
  if [ -e "$H/.config/$f.antes-estacion" ]; then mv "$H/.config/$f.antes-estacion" "$H/.config/$f"; fi
done
echo "Pantalla de inicio de sesión restaurada."

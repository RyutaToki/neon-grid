#!/usr/bin/env bash
# Pantalla de inicio de sesión (Plasma Login Manager): fondo, colores y fuentes del diseño.
# Se ejecuta con sudo. No reinicia nada: se ve la próxima vez que cierres sesión o arranques.
# Se deshace con: sudo bash scripts/login_quitar.sh
set -eu
[ "$(id -u)" = 0 ] || { echo "Ejecútalo con sudo."; exit 1; }
[ -n "${SUDO_USER:-}" ] || { echo "Ejecútalo con sudo desde tu usuario."; exit 1; }
getent passwd plasmalogin >/dev/null || { echo "Este equipo no usa Plasma Login Manager; no se cambia nada."; exit 1; }
R="$(cd "$(dirname "$0")/.." && pwd)"
U="$(getent passwd "$SUDO_USER" | cut -d: -f6)"
H=/var/lib/plasmalogin
C=/etc/plasmalogin.conf

# 1. Copias de lo que había (solo la primera vez)
[ -e "$C.antes-estacion" ] || cp -a "$C" "$C.antes-estacion"
mkdir -p "$H/.config"
for f in kdeglobals plasmarc kcminputrc; do
  if [ -e "$H/.config/$f" ] && [ ! -e "$H/.config/$f.antes-estacion" ]; then cp -a "$H/.config/$f" "$H/.config/$f.antes-estacion"; fi
done

# 2. Fondo en una ruta que el usuario de la pantalla de acceso pueda leer
install -D -m 644 "$R/assets/fondo.png" /usr/share/wallpapers/estacion/fondo.png
G=(--file "$C" --group Greeter)
kwriteconfig6 "${G[@]}" --key WallpaperPluginId org.kde.image
W=("${G[@]}" --group Wallpaper --group org.kde.image --group General)
kwriteconfig6 "${W[@]}" --key Image file:///usr/share/wallpapers/estacion/fondo.png
kwriteconfig6 "${W[@]}" --key PreviewImage file:///usr/share/wallpapers/estacion/fondo.png
kwriteconfig6 "${W[@]}" --key FillMode 2

# 3. Colores, tema y fuentes
mkdir -p "$H/.local/share/color-schemes" "$H/.local/share/plasma/desktoptheme"
cp "$R/esquemas/NeonGrid.colors" "$H/.local/share/color-schemes/"
rm -rf "$H/.local/share/plasma/desktoptheme/NeonGrid"
cp -r "$R/tema-plasma/NeonGrid" "$H/.local/share/plasma/desktoptheme/"
for f in kdeglobals plasmarc kcminputrc; do
  if [ -e "$U/.config/$f" ]; then cp "$U/.config/$f" "$H/.config/$f"; fi
done
chown -R plasmalogin:plasmalogin "$H/.config" "$H/.local"

echo "Listo. Lo verás al cerrar sesión o en el próximo arranque."

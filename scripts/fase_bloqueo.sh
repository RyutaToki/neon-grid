#!/usr/bin/env bash
# Pantalla de bloqueo con el fondo del escritorio y sin pantalla de carga al entrar en la sesión.
set -eu
R="$(cd "$(dirname "$0")/.." && pwd)"
F=kscreenlockerrc
kwriteconfig6 --file $F --group Greeter --key WallpaperPlugin org.kde.image
kwriteconfig6 --file $F --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$R/assets/fondo.png"
kwriteconfig6 --file $F --group Greeter --group Wallpaper --group org.kde.image --group General --key PreviewImage "file://$R/assets/fondo.png"
kwriteconfig6 --file $F --group Greeter --group Wallpaper --group org.kde.image --group General --key FillMode 2
kwriteconfig6 --file ksplashrc --group KSplash --key Engine none
kwriteconfig6 --file ksplashrc --group KSplash --key Theme None
# Notificaciones emergentes en la esquina inferior derecha (6 = abajo a la derecha)
kwriteconfig6 --file plasmanotifyrc --group Notifications --key PopupPosition 6

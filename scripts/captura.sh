#!/usr/bin/env bash
# Captura limpia en ENTORNO 2, que se crea si hace falta (sin ventanas) y vuelve a donde estabas. Uso: captura.sh nombre
D=org.kde.KWin; O=/VirtualDesktopManager; I=org.kde.KWin.VirtualDesktopManager
ACT=$(qdbus6 $D $O $I.current)
[ "$(qdbus6 $D $O $I.count)" -ge 2 ] || qdbus6 $D $O $I.createDesktop 1 "ENTORNO 2"
SEG=$(busctl --user --json=short get-property $D $O $I desktops | python3 -I -c 'import json,sys;print(json.load(sys.stdin)["data"][1][1])')
qdbus6 $D $O org.freedesktop.DBus.Properties.Set $I current "$SEG" 2>/dev/null || busctl --user set-property $D $O $I current s "$SEG"
sleep 1.2
spectacle -b -n -f -o "$HOME/neon-grid/capturas/$1.png" >/dev/null 2>&1
sleep 1.5
busctl --user set-property $D $O $I current s "$ACT"

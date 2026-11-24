#!/usr/bin/env bash
# Deja el escritorio como estaba antes del diseño ESTACIÓN.
#   ./restaurar.sh            restaura solo lo que tocó el diseño (recomendado)
#   ./restaurar.sh --completo además devuelve TODO ~/.config a la fecha de la copia
#                             (perderías ajustes de otras apps hechos después)
BACKUP="/home/ryutatoki/neon-grid/backup-20261103-183928"
set -u
[ -d "$BACKUP/.config" ] || { echo "No encuentro la copia en $BACKUP"; exit 1; }

echo "Se restaurará el escritorio desde: $BACKUP"
read -r -p "¿Continuar? [s/N] " r; [[ "$r" =~ ^[sS]$ ]] || exit 0

systemctl --user stop plasma-plasmashell

# Archivos de configuración que el diseño modifica
for f in kdeglobals kwinrc plasmarc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc \
         kglobalshortcutsrc konsolerc kcminputrc kscreenlockerrc ksplashrc plasmanotifyrc gtkrc gtkrc-2.0 gtk-3.0 gtk-4.0 Trolltech.conf \
         kwinrulesrc fish fastfetch elisarc; do
  rm -rf "$HOME/.config/$f"
  [ -e "$BACKUP/.config/$f" ] && cp -a "$BACKUP/.config/$f" "$HOME/.config/$f"
done

if [ "${1:-}" = "--completo" ]; then
  cp -a "$BACKUP/.config/." "$HOME/.config/"
fi

# Datos de Plasma, esquemas y perfiles
for d in plasma color-schemes konsole aurorae; do
  rm -rf "$HOME/.local/share/$d"
  [ -e "$BACKUP/.local/share/$d" ] && cp -a "$BACKUP/.local/share/$d" "$HOME/.local/share/$d"
done

# Volver al número de escritorios virtuales original
ORIG=$(kreadconfig6 --file "$BACKUP/.config/kwinrc" --group Desktops --key Number --default 1)
python3 - "$ORIG" <<'PY'
import json, subprocess, sys
keep = int(sys.argv[1])
out = subprocess.run(["busctl","--user","--json=short","get-property","org.kde.KWin","/VirtualDesktopManager","org.kde.KWin.VirtualDesktopManager","desktops"],capture_output=True,text=True).stdout
for d in json.loads(out)["data"][keep:]:
    subprocess.run(["qdbus6","org.kde.KWin","/VirtualDesktopManager","org.kde.KWin.VirtualDesktopManager.removeDesktop",d[1]])
PY

# Atajos de teclado originales
K="org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel setForeignShortcutKeys"
atajo() { busctl --user call $K "asa(ai)" 4 "$1" "$2" "$3" "$4" $5 >/dev/null 2>&1; }
atajo kwin "Switch to Desktop 1" KWin "Cambiar al escritorio 1" "2 4 83886128 0 0 0 4 285212720 0 0 0"
atajo kwin "Switch to Desktop 2" KWin "Cambiar al escritorio 2" "2 4 83886129 0 0 0 4 285212721 0 0 0"
# Script de entornos dinámicos fuera, y Meta+N vuelve a su uso original
kpackagetool6 -t KWin/Script -r neongrid-entornos >/dev/null 2>&1
for n in 1 2 3 4 5 6 7 8 9; do
  busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel unregister ss kwin "ENTORNO $n" >/dev/null 2>&1
  atajo plasmashell "activate task manager entry $n" plasmashell x "1 4 $((268435504 + n)) 0 0 0"
done

qdbus6 org.kde.KWin /KWin reconfigure >/dev/null 2>&1
kbuildsycoca6 >/dev/null 2>&1
systemctl --user start plasma-plasmashell
sleep 4
# Aplicar en caliente los temas que había
TEMA=$(kreadconfig6 --file "$BACKUP/.config/plasmarc" --group Theme --key name --default default)
COLOR=$(kreadconfig6 --file "$BACKUP/.config/kdeglobals" --group General --key ColorScheme --default BreezeDark)
plasma-apply-desktoptheme "$TEMA" >/dev/null 2>&1
plasma-apply-colorscheme "$COLOR" >/dev/null 2>&1
if [ -e /etc/plasmalogin.conf.antes-estacion ]; then echo "Para la pantalla de inicio de sesión ejecuta también: sudo bash $(dirname "$0")/scripts/login_quitar.sh"; fi
echo "Hecho. Si algún color o atajo no vuelve del todo, cierra sesión y entra de nuevo."

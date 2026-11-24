#!/bin/bash
# Deshace el RGB de la pantalla de inicio de sesión (plasmalogin) si da problemas.
# Desde una consola de texto (Ctrl+Alt+F3): bash ~/neon-grid/bloqueo/deshacer-inicio-sesion.sh
set -e
sudo cp /etc/plasmalogin.conf.bak-20261123 /etc/plasmalogin.conf
PL=/var/lib/plasmalogin/.config
sudo cp $PL/kwinrc.bak-20261123 $PL/kwinrc
sudo cp $PL/kcminputrc.bak-20261123 $PL/kcminputrc
echo "Inicio de sesión restaurado. Reinicia con: sudo systemctl restart plasmalogin"

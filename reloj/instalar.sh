#!/usr/bin/env bash
# Instala o actualiza el reloj flotante y lo deja arrancando con la sesión.
set -eu
R="$(cd "$(dirname "$0")/.." && pwd)"
D=~/.local/share/neongrid-reloj
mkdir -p "$D" ~/.local/bin ~/.config/systemd/user
rm -rf "$D/comun"; cp -r "$R/plasmoides/_comun" "$D/comun"
install -m 644 "$R/reloj/Reloj.qml" "$D/"
install -m 755 "$R/reloj/neongrid-reloj" ~/.local/bin/
install -m 644 "$R/reloj/neongrid-reloj.service" ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable neongrid-reloj >/dev/null 2>&1
systemctl --user restart neongrid-reloj

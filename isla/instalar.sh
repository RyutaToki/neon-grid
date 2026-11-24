#!/usr/bin/env bash
# Instala el puente de la isla dinámica con Claude Code (servicio de usuario neongrid-isla).
set -eu
R="$(cd "$(dirname "$0")" && pwd)"
install -Dm755 "$R/neongrid-isla" "$HOME/.local/bin/neongrid-isla"
install -Dm644 "$R/neongrid-isla.service" "$HOME/.config/systemd/user/neongrid-isla.service"
mkdir -p "$HOME/claude"
systemctl --user daemon-reload
systemctl --user enable neongrid-isla.service >/dev/null 2>&1
systemctl --user restart neongrid-isla.service
echo "instalado neongrid-isla"

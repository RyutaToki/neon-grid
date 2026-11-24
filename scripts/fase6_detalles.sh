#!/usr/bin/env bash
# Fase 6: Konsole, fish y fastfetch.
set -eu
R="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p ~/.local/share/konsole ~/.config/fish/functions ~/.config/fastfetch
cp "$R/konsole/NeonGrid.colorscheme" "$R/konsole/NeonGrid.profile" ~/.local/share/konsole/
kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile NeonGrid.profile
cp "$R/fish/fish_prompt.fish" ~/.config/fish/functions/fish_prompt.fish
cp "$R/fastfetch/config.jsonc" ~/.config/fastfetch/config.jsonc
# RGB fuera de QML (Konsole, puntero del ratón y acento de KDE): servicio neongrid-rgb
mkdir -p ~/.local/bin ~/.config/systemd/user
install -m 755 "$R/rgb/neongrid-rgb" ~/.local/bin/
install -m 644 "$R/rgb/neongrid-rgb.service" ~/.config/systemd/user/
~/.local/bin/neongrid-rgb --generar
systemctl --user daemon-reload
systemctl --user enable neongrid-rgb >/dev/null 2>&1
systemctl --user restart neongrid-rgb

#!/usr/bin/env bash
# Retira del escritorio los accesos que crean Steam, Wine y otros lanzadores de juegos.
# No borra nada: los mueve a ~/.local/share/escritorio-retirados. No mira dentro de subcarpetas
# y no toca archivos, carpetas ni accesos de otros programas.
set -u
DIR=$(xdg-user-dir DESKTOP)
DEST="$HOME/.local/share/escritorio-retirados"
PATRON='^Exec=.*(steam://|steam-runtime|[[:space:]/]wine(64)?[[:space:]]|WINEPREFIX=|proton|lutris[: ]|heroic://|bottles-cli)'
find "$DIR" -maxdepth 1 -type f -name '*.desktop' -print0 | while IFS= read -r -d '' f; do
    if grep -qiE "$PATRON" "$f"; then
        mkdir -p "$DEST"
        mv --backup=numbered -- "$f" "$DEST/"
    fi
done

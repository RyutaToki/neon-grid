#!/usr/bin/env bash
# Instala el escritorio ESTACIÓN en una instalación limpia de CachyOS/Arch con KDE Plasma 6.
# Copia la carpeta neon-grid a tu carpeta personal (sin backup-* ni capturas) y ejecútalo.
set -eu
R="$(cd "$(dirname "$0")" && pwd)"
PAQUETES="imagemagick aurorae ksystemstats libksysguard plasma5support kirigami fastfetch inter-font ttf-jetbrains-mono noto-fonts-cjk pear-desktop steam cachyos-gaming-meta gamemode lib32-gamemode mangohud lib32-mangohud gamescope protonup-qt"

case "$R" in
  /run/media/*|/media/*|/mnt/*)
    echo "Estás ejecutándolo desde un USB. Copia antes la carpeta a tu carpeta personal:"
    echo "  cp -r \"$R\" ~/neon-grid && bash ~/neon-grid/instalar.sh"
    exit 1;;
esac
sigue() { read -r -p "$1 [s/N] " r; [[ "$r" =~ ^[sS]$ ]]; }

echo "== ESTACIÓN: instalador =="
echo "1) Copia de seguridad de tu escritorio actual"
PREVIO=$(sed -n 's/^BACKUP="\(.*\)"$/\1/p' "$R/restaurar.sh")
if [ -d "$PREVIO/.config" ]; then
  # Nunca sustituir la copia original por una hecha con el diseño ya aplicado.
  echo "   Ya existe $PREVIO: se conserva y restaurar.sh sigue apuntando a ella."
else
  B="$R/backup-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$B/.local/share"; chmod 700 "$B"
  cp -a ~/.config "$B/.config"
  for d in plasma color-schemes konsole aurorae; do
    if [ -e ~/.local/share/$d ]; then cp -a ~/.local/share/$d "$B/.local/share/"; fi
  done
  sed -i "s|^BACKUP=.*|BACKUP=\"$B\"|" "$R/restaurar.sh"
  echo "   Guardada en $B. restaurar.sh ya apunta a ella."
fi

echo "2) Paquetes (usa sudo): $PAQUETES"
echo "   Fuentes del diseño, reproductor Pear Desktop y Steam con sus compatibilidades (repositorios de CachyOS) para el acceso JUEGOS."
if sigue "   ¿Instalarlos con pacman?"; then
  sudo pacman -S --needed $PAQUETES
else
  echo "   Omitido. Sin las fuentes, los textos se verán distintos."
fi

echo "3) Fondo de pantalla"
echo "   Los colores de todo el escritorio se adaptan al fondo que elijas."
read -r -p "   Ruta de la imagen (Intro para usar assets/fondo.png y sus colores actuales): " FONDO_NUEVO
FONDO_NUEVO="${FONDO_NUEVO/#\~/$HOME}"
FONDO_NUEVO="${FONDO_NUEVO%\'}"; FONDO_NUEVO="${FONDO_NUEVO#\'}"
if [ -n "$FONDO_NUEVO" ]; then
  python3 "$R/scripts/aplicar_fondo.py" "$FONDO_NUEVO"
fi
echo "   Colores, decoración, tema y fuentes"
bash "$R/scripts/fase1_base.sh"
echo "4) Widgets"
bash "$R/scripts/instalar_widgets.sh"
echo "   Reloj flotante de la pantalla de arriba"
bash "$R/reloj/instalar.sh"
echo "   Isla dinámica con Claude Code (necesita claude instalado y con sesión iniciada)"
bash "$R/isla/instalar.sh"
echo "5) Entornos, atajos, barra superior, dock y columna derecha"
if sigue "   Esto sustituye tus paneles actuales. ¿Continuar?"; then
  bash "$R/scripts/fase_disposicion.sh"
fi
echo "6) Konsole, fish y fastfetch"
bash "$R/scripts/fase6_detalles.sh"
echo "7) Pear Desktop: activa su conexión con la playlist"
if ! ps -eo comm | grep -q '^electron'; then python3 "$R/scripts/pear_config.py"; else echo "   Pear está abierto: ciérralo y ejecuta scripts/pear_config.py"; fi
echo "   Pantalla de bloqueo con el fondo del diseño"
bash "$R/scripts/fase_bloqueo.sh"
echo "   Pantalla de inicio de sesión (usa sudo)"
if sigue "   ¿Aplicarla?"; then sudo bash "$R/scripts/login_aplicar.sh"; fi
echo "8) GE-Proton para Steam (unos 500 MB de descarga, sin sudo)"
if sigue "   ¿Descargarlo?"; then bash "$R/scripts/proton_ge.sh"; fi
echo "9) Extras (RGB de KWin y periféricos, DeepCool, mando, streaming, Firefox)"
if sigue "   ¿Revisarlos uno a uno?"; then bash "$R/scripts/extras.sh"; fi
echo "Listo. Cierra sesión y vuelve a entrar para que todo cargue con las fuentes nuevas."

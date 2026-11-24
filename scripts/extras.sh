#!/usr/bin/env bash
# Partes opcionales de ESTACIÓN que dependen del hardware o tocan el sistema (algunas usan sudo).
# Cada paso pregunta antes. Se puede ejecutar solo: bash scripts/extras.sh
set -eu
R="$(cd "$(dirname "$0")/.." && pwd)"
sigue() { read -r -p "$1 [s/N] " r; [[ "$r" =~ ^[sS]$ ]]; }
servicio() {   # servicio <archivo .service> [<ejecutable>]
  install -Dm644 "$1" ~/.config/systemd/user/"$(basename "$1")"
  [ -n "${2:-}" ] && install -Dm755 "$2" ~/.local/bin/"$(basename "$2")"
  systemctl --user daemon-reload
  systemctl --user enable --now "$(basename "$1")" >/dev/null 2>&1 || true
}

echo "== Extras de ESTACIÓN =="

echo "a) Puntero RGB y tinte RGB de menús de Plasma, Dolphin y escritorio (efecto de KWin compilado; usa sudo)"
if sigue "   ¿Compilar e instalar neongrid_halo?"; then
  sudo pacman -S --needed base-devel qt6-base qt6-declarative kwin kconfig kcoreaddons
  bash "$R/halo/compilar.sh"
  sudo install -Dm755 "$R/halo/build/neongrid_halo.so" /usr/lib/qt6/plugins/kwin/effects/plugins/neongrid_halo.so
  sed "s/TU_USUARIO/$USER/g" "$R/halo/neongrid-halo.hook" | sudo install -Dm644 /dev/stdin /etc/pacman.d/hooks/neongrid-halo.hook
  kwriteconfig6 --file kwinrc --group Plugins --key neongrid_haloEnabled true
  qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect neongrid_halo >/dev/null || true
  echo "   Apps teñidas: kwinrc [Effect-neongrid_halo] Clases (por defecto dolphin)."
fi

echo "b) RGB de periféricos con OpenRGB (placa, ratón, cascos, teclado)"
if sigue "   ¿Instalar OpenRGB y sus servicios?"; then
  sudo pacman -S --needed openrgb
  servicio "$R/rgb/openrgb-servidor.service"
  servicio "$R/rgb/neongrid-rgb-perifericos.service" "$R/rgb/neongrid-rgb-perifericos"
fi

echo "c) Pantalla del disipador DeepCool AK DIGITAL (temperatura y uso)"
if sigue "   ¿Tienes uno y lo quieres activar? (usa sudo para la regla udev)"; then
  sudo install -Dm644 "$R/deepcool/70-deepcool.rules" /etc/udev/rules.d/70-deepcool.rules
  sudo udevadm control --reload && sudo udevadm trigger
  servicio "$R/deepcool/neongrid-deepcool.service" "$R/deepcool/neongrid-deepcool"
fi

echo "d) Mando Xbox en los menús JUEGOS y ENERGÍA"
if sigue "   ¿Activar el servicio neongrid-mando?"; then
  servicio "$R/mando/neongrid-mando.service" "$R/mando/neongrid-mando"
fi

echo "e) Streaming con Sunshine/Moonlight: oscurece y apaga pantallas al conectarse un cliente"
echo "   (ajusta SERIE_CAPTURADO y los conectores DP-1/DP-2 dentro de sistema/pantallas-moonlight)"
if sigue "   ¿Instalar pantallas-moonlight?"; then
  sudo pacman -S --needed ddcutil
  servicio "$R/sistema/pantallas-moonlight.service" "$R/sistema/pantallas-moonlight"
fi

echo "f) Escritorio limpio: retira los accesos que crean Steam/Wine en el escritorio (no borra nada)"
if sigue "   ¿Activarlo?"; then
  install -Dm755 "$R/sistema/escritorio-limpio.sh" ~/.local/bin/escritorio-limpio.sh
  install -Dm644 "$R/sistema/escritorio-limpio.service" ~/.config/systemd/user/escritorio-limpio.service
  servicio "$R/sistema/escritorio-limpio.path"
fi

echo "g) Firefox: nueva pestaña con el fondo y acento RGB en la interfaz"
PERFIL=$(ls -d ~/.config/mozilla/firefox/*.default-release ~/.mozilla/firefox/*.default-release 2>/dev/null | head -1 || true)
if [ -n "$PERFIL" ] && sigue "   ¿Aplicarlo al perfil $PERFIL? (cierra Firefox antes)"; then
  mkdir -p "$PERFIL/chrome"
  cp "$R/firefox/chrome/"* "$PERFIL/chrome/"
  [ -e "$PERFIL/user.js" ] && cp "$PERFIL/user.js" "$PERFIL/user.js.antes-neongrid"
  cp "$R/firefox/user.js" "$PERFIL/user.js"
fi

echo "h) Mando Vader 5 Pro: app de botones en https://github.com/RyutaToki/vader5-padctl-gui"
echo "Extras terminados."

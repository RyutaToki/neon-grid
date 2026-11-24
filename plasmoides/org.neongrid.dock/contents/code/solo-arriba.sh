#!/bin/sh
# SOLO ARRIBA (2026-11-24): el monitor de abajo (DP-2) también tiene conectada la Xbox.
# Alterna entre apagar DP-2 para que el sistema use solo la pantalla de arriba (DP-1) y volver a encenderlo
# como principal y debajo, como en la distribución del 2026-11-05. Plasma mueve los paneles a DP-1 mientras tanto.
abajo=DP-2
encendida() {
    for f in /sys/class/drm/card*-$abajo/enabled; do
        read -r v < "$f" 2>/dev/null && [ "$v" = enabled ] && return 0
    done
    return 1
}
esperar() { for _ in 1 2 3 4 5 6; do encendida && return 0; sleep 0.5; done; return 1; }

if encendida; then
    kscreen-doctor output.$abajo.disable
else
    kscreen-doctor output.$abajo.enable output.$abajo.priority.1 output.$abajo.position.0,1440
    # A veces el driver rechaza el formato de color de la preferencia de eficiencia (ver pantallas-moonlight).
    esperar || kscreen-doctor output.$abajo.colorPowerTradeoff.preferAccuracy output.$abajo.enable \
        output.$abajo.priority.1 output.$abajo.position.0,1440
fi

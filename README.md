# ESTACIÓN · neon-grid

Personalización completa de **KDE Plasma 6 (Wayland)** para CachyOS / Arch: escritorio estilo HUD con acento **RGB arcoíris animado**, widgets propios, fondo *matrix*, dock inferior con isla dinámica de **Claude Code**, menús a pantalla completa para juegos y servicios para periféricos.

## Qué incluye

| Carpeta | Contenido |
|---|---|
| `plasmoides/` | Widgets QML: `dock` (accesos, JUEGOS/ENERGÍA a pantalla completa), `isla` (Claude Code en el panel), `lanzador`, `estado` (red, batería, reloj), `consumo` (CPU/RAM/GPU/disco), `playlist` (MPRIS), `perifericos` (baterías UPower), `barra`, `escuadra`. `_comun/` tiene `Rgb.qml`, la paleta y piezas compartidas |
| `fondo-matrix/` | Fondo animado con shader (tono RGB sincronizado) |
| `tema-plasma/`, `esquemas/`, `decoracion/`, `cursor/` | Tema de Plasma, esquema de colores, decoración de ventanas QML animada y cursor NeonGrid |
| `bloqueo/` | Pantalla de bloqueo propia y ajustes del inicio de sesión (Plasma Login Manager) |
| `halo/` | Efecto de KWin en C++: puntero RGB y tinte RGB de menús de Plasma, Dolphin y el escritorio |
| `rgb/` | Servicio `neongrid-rgb` (Konsole RGB) y `neongrid-rgb-perifericos` (OpenRGB) |
| `isla/` | Puente `neongrid-isla`: `claude -p` persistente servido en 127.0.0.1 para la isla del panel |
| `reloj/` | Reloj flotante siempre encima en la pantalla secundaria |
| `mando/` | Navegación con mando Xbox en los menús JUEGOS y ENERGÍA |
| `deepcool/` | Pantalla del disipador DeepCool AK DIGITAL (temperatura / uso) |
| `kwin-script/` | Scripts de KWin (pantalla de los juegos, entornos) |
| `konsole/`, `fish/`, `fastfetch/` | Terminal a juego |
| `firefox/` | Nueva pestaña con el fondo y acento RGB en la interfaz (`userChrome.css`) |
| `sistema/` | `pantallas-moonlight` (Sunshine/Moonlight: oscurece y apaga pantallas al conectarse), `escritorio-limpio` |
| `scripts/` | Fases del instalador, generadores de temas/cursor, ajustes |

La app de botones del mando Vader 5 Pro está en su propio repositorio: [vader5-padctl-gui](https://github.com/RyutaToki/vader5-padctl-gui).

## Instalación

```bash
git clone https://github.com/RyutaToki/neon-grid ~/neon-grid
bash ~/neon-grid/instalar.sh
```

El instalador hace una copia de seguridad de tu escritorio (`restaurar.sh` la recupera), instala paquetes con `pacman` (pregunta antes), adapta los colores al fondo que elijas y aplica tema, widgets, paneles, Konsole, bloqueo e inicio de sesión. Al final ofrece los **extras** (`scripts/extras.sh`, también ejecutable por separado): efecto de KWin compilado, OpenRGB, DeepCool, mando, streaming y Firefox.

Requisitos: Plasma 6 en Wayland, `qt6-declarative`, `python3`. La isla necesita [Claude Code](https://claude.com/claude-code) instalado y con sesión iniciada.

## Notas

- Pensado para dos monitores 2560×1440 (DP-2 abajo como principal, DP-1 arriba). `sistema/pantallas-moonlight` lleva el número de serie y conectores de esos monitores: ajústalos a los tuyos.
- El efecto `halo` se compila contra la versión de KWin instalada; el hook de pacman lo recompila tras cada actualización.
- Para que más aplicaciones se tiñan en RGB: `kwriteconfig6 --file kwinrc --group Effect-neongrid_halo --key Clases "dolphin,otra"`.

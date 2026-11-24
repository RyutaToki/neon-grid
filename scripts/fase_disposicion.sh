#!/usr/bin/env bash
# Escritorios, atajos y disposición: sustituye la barra de tareas por la barra superior y el dock.
set -eu
R="$(cd "$(dirname "$0")/.." && pwd)"
# Entornos dinámicos: se empieza con ENTORNO 1 y el script de KWin crea los demás con Meta+N.
python3 -I - <<'PY'
import json, subprocess
o = subprocess.run(["busctl","--user","--json=short","get-property","org.kde.KWin","/VirtualDesktopManager","org.kde.KWin.VirtualDesktopManager","desktops"],capture_output=True,text=True).stdout
for i, d in enumerate(json.loads(o)["data"]):
    subprocess.run(["qdbus6","org.kde.KWin","/VirtualDesktopManager","org.kde.KWin.VirtualDesktopManager.setDesktopName",d[1],f"ENTORNO {i+1}"])
PY
# Atajos: Meta+1 a Meta+9 quedan para el script. Se liberan de sus usos por defecto.
K="org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel setForeignShortcutKeys"
atajo() { busctl --user call $K "asa(ai)" 4 "$1" "$2" "$3" "$4" $5; }
for n in 1 2 3 4 5 6 7 8 9; do atajo plasmashell "activate task manager entry $n" plasmashell x 0; done
atajo kwin "Switch to Desktop 1" KWin "Cambiar al escritorio 1" "2 4 83886128 0 0 0 4 285212720 0 0 0"
atajo kwin "Switch to Desktop 2" KWin "Cambiar al escritorio 2" "2 4 83886129 0 0 0 4 285212721 0 0 0"
P="$R/kwin-script/neongrid-entornos"
if kpackagetool6 -t KWin/Script -s neongrid-entornos >/dev/null 2>&1; then kpackagetool6 -t KWin/Script -u "$P" >/dev/null; else kpackagetool6 -t KWin/Script -i "$P" >/dev/null; fi
kwriteconfig6 --file kwinrc --group Plugins --key neongrid-entornosEnabled true
P="$R/kwin-script/neongrid-juegos"
if kpackagetool6 -t KWin/Script -s neongrid-juegos >/dev/null 2>&1; then kpackagetool6 -t KWin/Script -u "$P" >/dev/null; else kpackagetool6 -t KWin/Script -i "$P" >/dev/null; fi
kwriteconfig6 --file kwinrc --group Plugins --key neongrid-juegosEnabled true
qdbus6 org.kde.KWin /KWin reconfigure

qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
var viejos = panels();
var t = new Panel; t.location='top'; t.height=45; t.floating=false; t.hiding='dodgewindows'; t.lengthMode='fill'; t.opacity='translucent';
t.addWidget('org.neongrid.barra');
t.addWidget('org.kde.plasma.panelspacer');
var isla = t.addWidget('org.neongrid.isla'); isla.globalShortcut = 'Meta+C';
t.addWidget('org.kde.plasma.panelspacer');
t.addWidget('org.kde.plasma.systemtray');
t.addWidget('org.neongrid.estado');
var d = new Panel; d.location='bottom'; d.height=66; d.floating=false; d.hiding='dodgewindows'; d.opacity='opaque'; d.lengthMode='fit'; d.alignment='center';
d.addWidget('org.neongrid.lanzador');
d.addWidget('org.neongrid.dock');
viejos.forEach(function(p){ p.remove(); });
var e = desktopForScreen(0) || desktops()[0];
e.widgets().forEach(function(w){ if (w.type.indexOf('org.neongrid.')===0) w.remove(); });
e.addWidget('org.neongrid.consumo',1456,32,384,240);
e.addWidget('org.neongrid.playlist',1456,272,384,416);
e.addWidget('org.neongrid.perifericos',1456,688,384,208);
var o=''; panels().forEach(function(p){ o+='panel '+p.id+' '+p.location+' h='+p.height+' fl='+p.floating+' ['+p.widgets().map(function(w){return w.type})+'] '+JSON.stringify(p.geometry||0)+'\n'; }); print(o);
"

# Bandeja: se conserva porque de ella dependen las notificaciones y los menús de red y sonido,
# pero todo queda plegado tras una flecha. Reabrir: clic derecho en la flecha > Configurar.
# Después, con Plasma parado, se fijan las posiciones exactas de los widgets.
sleep 2
systemctl --user stop plasma-plasmashell
python3 "$R/scripts/ajustar_applets.py"
systemctl --user start plasma-plasmashell

// Entornos dinámicos: Meta+N abre el entorno N y crea los que falten hasta llegar a él.
// Al salir de ellos, los entornos vacíos del final se borran. ENTORNO 1 nunca se borra.
var MAXIMO = 9;

function tieneVentanas(escritorio) {
    var lista = workspace.windowList();
    for (var i = 0; i < lista.length; i++) {
        var w = lista[i];
        if (!(w.normalWindow || w.dialog) || w.onAllDesktops) continue;
        for (var j = 0; j < w.desktops.length; j++) {
            if (w.desktops[j].id === escritorio.id) return true;
        }
    }
    return false;
}

function limpiar() {
    var d = workspace.desktops;
    for (var i = d.length - 1; i >= 1; i--) {
        if (d[i].id === workspace.currentDesktop.id || tieneVentanas(d[i])) break;
        workspace.removeDesktop(d[i]);
    }
}

var espera = new QTimer();
espera.singleShot = true;
espera.interval = 500;
espera.timeout.connect(limpiar);
function programarLimpieza() { espera.start(); }

function irA(n) {
    while (workspace.desktops.length < n) {
        var pos = workspace.desktops.length;
        workspace.createDesktop(pos, "ENTORNO " + (pos + 1));
    }
    workspace.currentDesktop = workspace.desktops[n - 1];
}

function atajo(n) {
    registerShortcut("ENTORNO " + n, "Ir al ENTORNO " + n + " (lo crea si no existe)", "Meta+" + n, function () { irA(n); });
}
for (var n = 1; n <= MAXIMO; n++) atajo(n);

function vigilar(w) { w.desktopsChanged.connect(programarLimpieza); }
workspace.windowList().forEach(vigilar);
workspace.windowAdded.connect(function (w) { vigilar(w); programarLimpieza(); });
workspace.windowRemoved.connect(programarLimpieza);
workspace.currentDesktopChanged.connect(programarLimpieza);
programarLimpieza();

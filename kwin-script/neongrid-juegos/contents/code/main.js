// Coloca cada juego nuevo en la pantalla elegida con el botón del dock (kwinrc, grupo Script-neongrid-juegos, clave arriba).
// Si solo hay una pantalla encendida, como en MODO REMOTO, no se mueve nada.
var JUEGO = /^(steam_app_|gamescope)/i;

function pantallaElegida() {
    var arriba = String(readConfig("arriba", false)) === "true";
    var elegida = null;
    workspace.screens.forEach(function (s) {
        if (!elegida || (arriba ? s.geometry.y < elegida.geometry.y : s.geometry.y > elegida.geometry.y)) elegida = s;
    });
    return elegida;
}

workspace.windowAdded.connect(function (w) {
    if (!w.normalWindow || !JUEGO.test(w.resourceClass)) return;
    var destino = pantallaElegida();
    if (destino && w.output !== destino) workspace.sendClientToScreen(w, destino);
});

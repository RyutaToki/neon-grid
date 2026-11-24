// Reloj flotante translúcido. Lo coloca y lo mantiene encima la regla de KWin «neongrid-reloj»,
// que escribe neongrid-reloj al arrancar. No recibe clics ni foco: los clics pasan a la ventana de debajo.
// Argumento: conector de la pantalla donde debe verse; si esa pantalla se apaga, el reloj se oculta.
import QtQuick
import QtQuick.Window
import "comun"
import "comun/Pal.js" as Pal

Window {
    id: v
    title: "ESTACIÓN · Reloj"
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus
    color: "transparent"
    width: 330; height: 132

    readonly property string conector: { var a = Qt.application.arguments; return a[a.length - 1] }
    readonly property bool hayPantalla: {
        var s = Qt.application.screens
        for (var i = 0; i < s.length; i++) if (s[i].name === conector) return true
        return false
    }
    visible: hayPantalla

    property string hora: "--:--"
    property string seg: "--"
    property string fecha: "—"
    readonly property var dias: ["DOMINGO", "LUNES", "MARTES", "MIÉRCOLES", "JUEVES", "VIERNES", "SÁBADO"]
    function pad(n) { return (n < 10 ? "0" : "") + n }
    function tic() {
        var d = new Date()
        hora = pad(d.getHours()) + ":" + pad(d.getMinutes())
        seg = pad(d.getSeconds())
        fecha = dias[d.getDay()] + " · " + pad(d.getDate()) + "." + pad(d.getMonth() + 1) + "." + d.getFullYear()
    }
    Timer { interval: 1000; running: v.visible; repeat: true; triggeredOnStart: true; onTriggered: v.tic() }

    Item {
        width: 388; height: 155; transformOrigin: Item.TopLeft; scale: Pal.escala

        Chaflan { anchors.fill: parent; tr: 14; bl: 14; relleno: Qt.alpha(Pal.panel, 0.66); borde: Qt.alpha(Rgb.neon, 0.55); diagonales: false }
        Chaflan { x: 0; y: 0; width: 96; height: 24; br: 10; relleno: Qt.alpha(Rgb.neon, 0.85) }
        Mono { x: 12; y: 5; text: "HORA"; color: Pal.base; font.weight: Font.Bold; tracking: 3 }
        Mono { x: 110; y: 6; text: "時刻"; color: Pal.medio; font.family: Pal.cjk; tracking: 3 }
        Mono { anchors.right: parent.right; anchors.rightMargin: 24; y: 6; text: "◢ EN LÍNEA"; color: Qt.alpha(Rgb.neon, 0.9); tracking: 2.4 }

        // Dígitos con glitch, igual que el reloj de la barra superior.
        Item {
            id: reloj
            x: 22; y: 34
            width: base.implicitWidth; height: base.implicitHeight
            Repeater {
                model: [ {y: 14, h: 10, dx: 6}, {y: 34, h: 8, dx: -4}, {y: 52, h: 10, dx: 7} ]
                Item {
                    x: modelData.dx; y: modelData.y; width: reloj.width; height: modelData.h; clip: true
                    Text { y: -modelData.y; text: v.hora; color: Qt.alpha(Rgb.neon, 0.55); font: base.font }
                }
            }
            Text {
                id: base; text: v.hora; color: Pal.texto
                font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 64
                font.letterSpacing: 1; font.features: { "tnum": 1 }
                style: Text.Raised; styleColor: Qt.alpha(Pal.base, 0.6)
            }
        }
        Mono { anchors.left: reloj.right; anchors.leftMargin: 10; anchors.baseline: reloj.bottom; anchors.baselineOffset: -18
            text: v.seg; color: Rgb.neon; font.weight: Font.Bold; font.pixelSize: 20; tracking: 1; font.features: { "tnum": 1 } }

        Rectangle { x: 22; y: 116; width: parent.width - 44; height: 1; color: Qt.alpha(Pal.linea, 0.9) }
        Mono { x: 22; y: 125; text: v.fecha; color: Pal.texto2; tracking: 2.2 }
    }
}

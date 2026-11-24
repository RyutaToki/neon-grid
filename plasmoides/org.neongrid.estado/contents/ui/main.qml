import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import "comun"
import "comun/Pal.js" as Pal

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.constraintHints: Plasmoid.CanFillArea
    Layout.minimumWidth: 330; Layout.preferredWidth: 330; Layout.maximumWidth: 330; Layout.fillHeight: true

    property string hora: "--:--"
    property string fecha: "—"
    property string red: "—"
    property bool redActiva: false
    property string bat: "—"
    property bool batCritica: false

    readonly property var dias: ["DOM","LUN","MAR","MIÉ","JUE","VIE","SÁB"]
    function pad(n) { return (n < 10 ? "0" : "") + n }
    function tic() {
        var d = new Date()
        hora = pad(d.getHours()) + ":" + pad(d.getMinutes())
        fecha = dias[d.getDay()] + " " + pad(d.getDate()) + "." + pad(d.getMonth() + 1)
    }
    Timer { interval: 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.tic() }

    readonly property string cmdRed: "nmcli -t -f TYPE,STATE dev 2>/dev/null"
    readonly property string cmdBat: "sh -c 'for b in /sys/class/power_supply/BAT*; do [ -e \"$b/capacity\" ] && { c=; s=; read -r c < \"$b/capacity\"; read -r s < \"$b/status\"; echo \"$c $s\"; } 2>/dev/null && break; done'"
    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => {
            var out = (data["stdout"] || "").trim()
            if (src === root.cmdRed) {
                var lineas = out.split("\n"), wifi = false, cable = false
                for (var i = 0; i < lineas.length; i++) {
                    var c = lineas[i].split(":")
                    if (c[1] === "connected" || c[1] === "conectado") {
                        if (c[0] === "wifi") wifi = true
                        if (c[0] === "ethernet") cable = true
                    }
                }
                root.redActiva = wifi || cable
                root.red = wifi ? "WI-FI" : (cable ? "CABLE" : "SIN RED")
            } else if (src === root.cmdBat) {
                var m = out.split(" ")
                if (out === "") { root.bat = "—"; root.batCritica = false }
                else { root.bat = m[0] + "%"; root.batCritica = parseInt(m[0]) <= 10 && m[1] !== "Charging" }
            }
            disconnectSource(src)
        }
    }
    Timer { interval: 15000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { ex.connectSource(root.cmdRed); ex.connectSource(root.cmdBat) } }

    function abrir(kcm) { ex.connectSource("systemsettings " + kcm) }

    fullRepresentation: Item {
        Layout.minimumWidth: 330; Layout.preferredWidth: 330; Layout.maximumWidth: 330; Layout.fillHeight: true
        Item {
        width: 470; height: 64; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        transformOrigin: Item.Right; scale: Pal.escalaBarra
        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: reloj.left; anchors.rightMargin: 24
            spacing: 22
            Mono {
                anchors.verticalCenter: parent.verticalCenter
                text: "◢ " + root.red; color: root.redActiva ? Rgb.neon : Pal.apagado; font.pixelSize: 13; tracking: 2
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.abrir("kcm_networkmanagement") }
            }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Mono { text: "BAT"; color: root.batCritica ? Pal.alerta : Pal.apagado; font.pixelSize: 13; tracking: 2 }
                Mono { text: root.bat; color: root.batCritica ? Pal.alerta : Pal.texto2; font.weight: Font.Bold; font.pixelSize: 13; tracking: 1.6 }
            }
            Rectangle { width: 1; height: 24; color: Pal.linea; anchors.verticalCenter: parent.verticalCenter }
            Mono { anchors.verticalCenter: parent.verticalCenter; text: root.fecha; color: Pal.texto2; font.pixelSize: 13; tracking: 2 }
        }
        // Reloj con glitch: copia desplazada en franjas, dígitos blancos encima.
        Item {
            id: reloj
            anchors.right: parent.right; anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            width: base.implicitWidth; height: base.implicitHeight
            Repeater {
                model: [ {y: 7, h: 6, dx: 4}, {y: 17, h: 5, dx: -3}, {y: 27, h: 6, dx: 5} ]
                Item {
                    x: modelData.dx; y: modelData.y; width: reloj.width; height: modelData.h; clip: true
                    Text {
                        y: -modelData.y; text: root.hora; color: Pal.medio
                        font: base.font
                    }
                }
            }
            Text {
                id: base; text: root.hora; color: Pal.texto
                font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 31
                font.letterSpacing: 0.5; font.features: { "tnum": 1 }
            }
        }
        }
    }
}

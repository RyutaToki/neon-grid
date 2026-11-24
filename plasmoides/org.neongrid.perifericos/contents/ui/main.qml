import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import "comun"
import "comun/Pal.js" as Pal

// Batería de los periféricos inalámbricos según UPower (ratón, teclado, mando, auriculares...).
PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    // [{tipo, nombre, pct, estado}]
    property var equipos: []

    readonly property var iconos: ({
        mouse: "M12 3C8.700 3 6 5.700 6 9L6 15C6 18.300 8.700 21 12 21C15.300 21 18 18.300 18 15L18 9C18 5.700 15.300 3 12 3ZM12 7L12 10",
        keyboard: "M3 7L21 7L21 17L3 17ZM6.500 10L7.500 10M10 10L11 10M13.500 10L14.500 10M17 10L18 10M8 14L16 14",
        gaming: "M7 7L17 7C19.200 7 21 8.800 21 11L22 16C22 17.700 20 18.700 18.600 17.700L16 15L8 15L5.400 17.700C4 18.700 2 17.700 2 16L3 11C3 8.800 4.800 7 7 7ZM7 9.500L7 12.500M5.500 11L8.500 11M15.500 10.500L15.600 10.500M17.500 12L17.600 12",
        headset: "M4 15L4 12C4 7.600 7.600 4 12 4C16.400 4 20 7.600 20 12L20 15M4 15L7 15L7 20L4 20ZM17 15L20 15L20 20L17 20Z",
        otro: "M3 8L18 8L18 16L3 16ZM20 11L20 13"
    })
    function tipoDe(ruta) {
        var t = (ruta.match(/devices\/([a-z]+)/) || ["", "otro"])[1]
        if (t === "gaming" || t === "mouse" || t === "keyboard") return t
        if (t === "headset" || t === "headphones") return "headset"
        return "otro"
    }
    readonly property var nombresEstado: ({ charging: "CARGANDO", "fully-charged": "LLENA", discharging: "", "pending-charge": "EN ESPERA" })

    function leer(salida) {
        var partes = salida.split("@@HSC@@"), out = partes[0], lista = []
        var bloques = out.split(/\n(?=Device: )/)
        for (var i = 0; i < bloques.length; i++) {
            var b = bloques[i], ruta = (b.match(/^Device: (\S+)/) || [])[1]
            // Fuera la batería del propio equipo, la toma de corriente y el dispositivo resumen.
            if (!ruta || /DisplayDevice|line_power|battery_BAT/.test(ruta)) continue
            var pct = (b.match(/\n\s+percentage:\s+([\d.]+)%/) || [])[1]
            if (pct === undefined) continue
            var modelo = ((b.match(/\n\s+model:\s+(.+)/) || [])[1] || "").trim()
            var estado = ((b.match(/\n\s+state:\s+(\S+)/) || [])[1] || "")
            lista.push({ tipo: tipoDe(ruta), nombre: modelo || "Dispositivo", pct: Math.round(Number(pct)), estado: estado })
        }
        // Auriculares que UPower no ve (G733...): headsetcontrol -o json.
        try {
            var hs = JSON.parse((partes[1] || "").trim() || "{}").devices || []
            for (var j = 0; j < hs.length; j++) {
                var bat = hs[j].battery
                if (hs[j].status !== "success" || !bat) continue
                if (bat.status !== "BATTERY_AVAILABLE" && bat.status !== "BATTERY_CHARGING") continue
                lista.push({ tipo: "headset", nombre: (hs[j].vendor ? hs[j].vendor + " " : "") + (hs[j].product || "Auriculares"),
                             pct: Math.max(0, bat.level), estado: bat.status === "BATTERY_CHARGING" ? "charging" : "discharging" })
            }
        } catch (e) {}
        var orden = ["mouse", "keyboard", "headset", "gaming", "otro"]
        lista.sort(function (a, c) { return orden.indexOf(a.tipo) - orden.indexOf(c.tipo) || a.nombre.localeCompare(c.nombre) })
        equipos = lista
    }
    function baja(e) { return e.pct <= 15 && e.estado !== "charging" && e.estado !== "fully-charged" }
    readonly property bool alerta: { for (var i = 0; i < equipos.length; i++) if (baja(equipos[i])) return true; return false }

    readonly property string cmd: "sh -c 'upower -d; echo @@HSC@@; headsetcontrol -b -o json 2>/dev/null'"
    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => { root.leer(data["stdout"] || ""); disconnectSource(src) }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: ex.connectSource(root.cmd) }

    readonly property int filas: Math.max(1, equipos.length)

    fullRepresentation: Item {
        Layout.minimumWidth: 384; Layout.minimumHeight: 120; Layout.fillWidth: true; Layout.fillHeight: true
        Item { x: 4; y: 5; width: 440; height: 66 + root.filas * 41; transformOrigin: Item.TopLeft; scale: Pal.escala

        Chaflan { anchors.fill: parent; tr: 12; bl: 12; relleno: Qt.alpha(Pal.panel, 0.85); borde: Pal.linea; diagonales: false }

        Text { x: 21; y: 19; text: "PERIFÉRICOS"; color: Pal.texto; font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 15; font.letterSpacing: 3.4 }
        Mono { x: 186; y: 22; text: "周辺機器"; color: Pal.medio; font.family: Pal.cjk; font.pixelSize: 11; tracking: 3 }
        Mono { anchors.right: parent.right; anchors.rightMargin: 21; y: 24
            text: root.alerta ? "◢ BATERÍA BAJA" : "◢ " + root.equipos.length + (root.equipos.length === 1 ? " ENLAZADO" : " ENLAZADOS")
            color: root.alerta ? Pal.alerta : (root.equipos.length ? Rgb.neon : Pal.apagado); tracking: 2.4 }

        Mono { visible: root.equipos.length === 0; x: 21; y: 62; text: "SIN PERIFÉRICOS CON BATERÍA"; color: Pal.apagado; tracking: 2 }

        Repeater {
            model: root.equipos
            Item {
                id: f
                readonly property bool critica: root.baja(modelData)
                readonly property color tono: critica ? Pal.alerta : Rgb.neon
                x: 21; y: 53 + index * 41; width: 398; height: 32
                Linea { x: 0; y: -3; lado: 18; trazo: 1.5; d: root.iconos[modelData.tipo]; color: f.critica ? Pal.alerta : Pal.texto2 }
                Row {
                    x: 28; spacing: 8
                    Mono { text: modelData.nombre.toUpperCase(); color: Pal.texto; font.pixelSize: 11; tracking: 1.6
                        width: Math.min(implicitWidth, 250); elide: Text.ElideRight }
                    Mono { visible: !!root.nombresEstado[modelData.estado]; text: "· " + (root.nombresEstado[modelData.estado] || ""); color: Pal.apagado; tracking: 0.8
                        anchors.baseline: parent.children[0].baseline }
                }
                Mono { anchors.right: parent.right; text: modelData.pct + "%"; color: f.tono; font.pixelSize: 11; tracking: 1.4 }
                Barra { x: 28; y: 19; width: parent.width - 28; height: 7; valor: modelData.pct / 100; lleno: f.tono }
            }
        }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import org.kde.ksysguard.sensors as Sensors
import "comun"
import "comun/Pal.js" as Pal

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    Sensors.Sensor { id: sCpu; sensorId: "cpu/all/usage"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sRamU; sensorId: "memory/physical/used"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sRamT; sensorId: "memory/physical/total" }
    Sensors.Sensor { id: sGpu; sensorId: "gpu/gpu0/usage"; updateRateLimit: 2000 }
    Sensors.Sensor { id: sGpuN; sensorId: "gpu/gpu0/name" }
    Sensors.Sensor { id: sDisco; sensorId: "disk/all/usedPercent"; updateRateLimit: 10000 }
    Sensors.Sensor { id: sTemp; sensorId: "cpu/all/averageTemperature"; updateRateLimit: 2000 }

    function num(s) { var v = Number(s.value); return (s.value === undefined || s.value === null || isNaN(v)) ? NaN : v }
    function pct(s) { var v = num(s); return isNaN(v) ? "—" : Math.round(v) + "%" }
    function gib(b) { return (b / 1073741824).toFixed(1) }

    property string modelo: ""
    property bool radeonIntegrada: false
    readonly property string nombreGpu: radeonIntegrada ? "Radeon integrada" : String(sGpuN.value || "").replace(/^.*\[(.*)\].*$/, "$1").split("/")[0]
    property string tipoDisco: ""
    property string vent: "—"
    property string bat: "—"
    property bool batCritica: false

    readonly property string cmdFijo: "sh -c 'grep -m1 \"model name\" /proc/cpuinfo | cut -d: -f2; lsblk -dno TRAN,ROTA $(findmnt -no SOURCE / | sed \"s/\\[.*//\" | xargs -r lsblk -no PKNAME | head -1 | sed \"s|^|/dev/|\") 2>/dev/null'"
    // Solo órdenes internas del shell: un único proceso cada 5 s.
    readonly property string cmdVivo: "sh -c 'f=; for x in /sys/class/hwmon/hwmon*/fan*_input; do read -r v < \"$x\" && { [ -z \"$f\" ] || [ \"$v\" -gt \"$f\" ]; } && f=$v; done 2>/dev/null; echo \"F:$f\"; for b in /sys/class/power_supply/BAT*; do [ -e \"$b/capacity\" ] && { c=; s=; read -r c < \"$b/capacity\"; read -r s < \"$b/status\"; echo \"B:$c:$s\"; } 2>/dev/null && break; done'"
    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => {
            var out = (data["stdout"] || "").trim()
            if (src === root.cmdFijo) {
                var l = out.split("\n")
                root.radeonIntegrada = /with Radeon/i.test(l[0] || "")
                var m = (l[0] || "").trim().replace(/^AMD\s+/, "").replace(/^Intel\(R\)\s+Core\(TM\)\s+/, "").replace(/\s+with .*$/, "").replace(/\s+\d+-Core.*$/, "")
                root.modelo = m
                root.tipoDisco = /nvme/.test(l[1] || "") ? "NVMe" : ((l[1] || "").trim().endsWith("1") ? "HDD" : "SSD")
            } else if (src === root.cmdVivo) {
                var ls = out.split("\n"); root.vent = "—"; root.bat = "—"; root.batCritica = false
                for (var i = 0; i < ls.length; i++) {
                    if (ls[i].indexOf("F:") === 0 && ls[i].length > 2) root.vent = ls[i].substring(2) + " RPM"
                    if (ls[i].indexOf("B:") === 0) {
                        var b = ls[i].split(":"); root.bat = b[1] + "%"
                        root.batCritica = parseInt(b[1]) <= 10 && b[2] !== "Charging"
                    }
                }
            }
            disconnectSource(src)
        }
    }
    Component.onCompleted: ex.connectSource(cmdFijo)
    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: ex.connectSource(root.cmdVivo) }

    readonly property real tempCpu: num(sTemp)
    readonly property bool alerta: batCritica || tempCpu >= 95

    fullRepresentation: Item {
        Layout.minimumWidth: 384; Layout.minimumHeight: 240; Layout.fillWidth: true; Layout.fillHeight: true
        Item { x: 4; y: 5; width: 440; height: 262; transformOrigin: Item.TopLeft; scale: Pal.escala

        Chaflan { x: 0; y: 0; width: 440; height: 262; tr: 12; bl: 12; relleno: Qt.alpha(Pal.panel, 0.85); borde: Pal.linea; diagonales: false }

        Text { x: 21; y: 19; text: "CONSUMO"; color: Pal.texto; font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 15; font.letterSpacing: 3.4 }
        Mono { x: 140; y: 22; text: "消費"; color: Pal.medio; font.family: Pal.cjk; font.pixelSize: 11; tracking: 3 }
        Mono { anchors.right: parent.right; anchors.rightMargin: 21; y: 24
            text: root.alerta ? "◢ ALERTA" : "◢ OK"; color: root.alerta ? Pal.alerta : Rgb.neon; tracking: 2.4 }

        Fila { y: 53; etiqueta: "CPU"; detalle: root.modelo; dato: root.pct(sCpu); valor: root.num(sCpu) / 100 }
        Fila { y: 94; etiqueta: "RAM"; detalle: ""
            dato: isNaN(root.num(sRamU)) || isNaN(root.num(sRamT)) ? "—" : root.gib(root.num(sRamU)) + " / " + Math.round(root.num(sRamT) / 1073741824) + " GB"
            valor: root.num(sRamU) / root.num(sRamT) }
        Fila { y: 135; etiqueta: "GPU"; detalle: root.nombreGpu; dato: root.pct(sGpu); valor: root.num(sGpu) / 100 }
        Fila { y: 176; etiqueta: "DISCO"; detalle: root.tipoDisco; dato: root.pct(sDisco); valor: root.num(sDisco) / 100 }

        Rectangle { x: 21; y: 220; width: 398; height: 1; color: Pal.linea }
        Mono { x: 21; y: 232; text: "CPU " + (isNaN(root.tempCpu) ? "—" : Math.round(root.tempCpu) + "°C"); color: Pal.apagado }
        Mono { anchors.horizontalCenter: parent.horizontalCenter; y: 232; text: "VENT " + root.vent; color: Pal.apagado }
        Mono { anchors.right: parent.right; anchors.rightMargin: 21; y: 232; text: "BAT " + root.bat; color: root.batCritica ? Pal.alerta : Pal.apagado }
        }
    }

    component Fila: Item {
        id: f
        property string etiqueta; property string detalle; property string dato; property real valor: 0
        x: 21; width: 398; height: 32
        Row {
            spacing: 8
            Mono { text: f.etiqueta; color: Pal.texto; font.pixelSize: 11; tracking: 2 }
            Mono { visible: f.detalle !== ""; text: "· " + f.detalle; color: Pal.apagado; tracking: 0.8; anchors.baseline: parent.children[0].baseline }
        }
        Mono { anchors.right: parent.right; text: f.dato; color: Rgb.neon; font.pixelSize: 11; tracking: 1.4 }
        Barra { x: 0; y: 19; width: parent.width; height: 7; valor: isNaN(f.valor) ? 0 : f.valor }
    }
}

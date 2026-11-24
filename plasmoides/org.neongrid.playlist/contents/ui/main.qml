import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import "comun"
import "comun/Pal.js" as Pal

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property string script: Qt.resolvedUrl("../code/mpris.py").toString().replace("file://", "")
    readonly property string cmdEstado: "python3 -I -S '" + script + "' estado"
    property var e: ({})
    readonly property bool hay: e.bus !== undefined
    readonly property bool sonando: hay && e.estado === "Playing"
    readonly property var cola: hay && e.cola ? e.cola : null

    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => {
            if (src === root.cmdEstado) {
                try { root.e = JSON.parse(data["stdout"] || "{}") } catch (err) { root.e = {} }
            }
            disconnectSource(src)
        }
    }
    Timer { interval: root.hay ? 1000 : 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: ex.connectSource(root.cmdEstado) }
    function orden(args) { if (hay) ex.connectSource("python3 -I -S '" + script + "' " + args); refresco.restart() }
    Timer { id: refresco; interval: 250; onTriggered: ex.connectSource(root.cmdEstado) }

    function tiempo(us) {
        if (!us || us <= 0) return "—"
        var s = Math.round(us / 1000000), m = Math.floor(s / 60); s = s % 60
        return (m < 10 ? "0" : "") + m + ":" + (s < 10 ? "0" : "") + s
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 384; Layout.minimumHeight: 416; Layout.fillWidth: true; Layout.fillHeight: true
        Item { x: 4; y: 1; width: 440; height: 468; transformOrigin: Item.TopLeft; scale: Pal.escala

        Chaflan { x: 0; y: 0; width: 440; height: 468; tr: 12; bl: 12; relleno: Qt.alpha(Pal.panel, 0.85); borde: Rgb.neon; diagonales: false }
        // Pestaña
        Chaflan { x: 0; y: 0; width: 116; height: 28; br: 12; relleno: Rgb.neon }
        Mono { x: 15; y: 7; text: "PLAYLIST"; color: Pal.base; font.weight: Font.Bold; font.pixelSize: 10; tracking: 3.2 }
        Mono { x: 129; y: 9; text: "再生中"; color: Pal.medio; font.family: Pal.cjk; font.pixelSize: 11; tracking: 3 }

        // Carátula
        Item {
            x: 21; y: 46; width: 104; height: 104
            Rectangle { anchors.fill: parent; color: "transparent"; border.color: Pal.medio; border.width: 1.2; antialiasing: true }
            Repeater { model: 13; Rectangle { x: 1; y: 4 + index * 8; width: 102; height: 1; color: Rgb.oscuro } }
            Text { anchors.centerIn: parent; text: "音"; color: Rgb.neon; font.family: Pal.cjk; font.pixelSize: 44
                visible: caratula.status !== Image.Ready
                layer.enabled: true; layer.effect: Brillo { radio: 0.3 } }
            Image { id: caratula; anchors.fill: parent; anchors.margins: 1; fillMode: Image.PreserveAspectCrop
                source: root.hay ? (root.e.caratula || "") : ""; asynchronous: true; cache: true; sourceSize: Qt.size(208, 208) }
        }
        // Datos
        Mono { x: 143; y: 52
            text: !root.hay ? "■ SIN REPRODUCTOR" : (root.sonando ? "▶ REPRODUCIENDO" : (root.e.estado === "Paused" ? "❚❚ EN PAUSA" : "■ DETENIDO"))
            color: root.sonando ? Rgb.neon : Pal.apagado; font.pixelSize: 10; tracking: 2.4 }
        Text { x: 143; y: 68; width: 276; elide: Text.ElideRight
            text: !root.hay ? "sin reproducción" : (root.e.titulo || "—")
            color: root.hay ? Pal.texto : Pal.apagado; font.family: Pal.titulo; font.styleName: "ExtraBold"; font.pixelSize: 18 }
        Mono { x: 143; y: 97; width: 276; elide: Text.ElideRight; tracking: 0.8
            text: !root.hay ? "—" : ([root.e.artista, root.e.album].filter(function (t) { return !!t }).join(" · ") || root.e.reproductor)
            color: Pal.apagado }
        // Ecualizador decorativo: se mueve solo si está sonando; no refleja el audio.
        Row {
            id: eq; x: 143; y: 120; height: 24; spacing: 2
            property int fase: 0
            Timer { interval: 220; running: root.sonando; repeat: true; onTriggered: eq.fase++ }
            Repeater {
                model: 18
                Item {
                    width: 6; height: 24
                    Rectangle {
                        anchors.bottom: parent.bottom; width: 6
                        height: root.sonando ? 5 + Math.abs(Math.sin((index * 1.7) + eq.fase * (0.45 + (index % 5) * 0.13))) * 18 : 3
                        color: index % 3 === 2 ? Rgb.neon : Pal.medio
                        Behavior on height { NumberAnimation { duration: 180 } }
                    }
                }
            }
        }

        Rectangle { x: 1; y: 166; width: 438; height: 1; color: Pal.linea }

        // Progreso
        Barra {
            x: 21; y: 180; width: 398; height: 7
            valor: root.hay && root.e.duracion > 0 ? root.e.posicion / root.e.duracion : 0
            MouseArea {
                anchors.fill: parent; anchors.margins: -5
                enabled: root.hay && root.e.puedeSaltar && root.e.duracion > 0
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: (m) => root.orden("saltar " + root.e.bus + " '" + root.e.id + "' " + Math.round(Math.max(0, m.x / width) * root.e.duracion))
            }
        }
        Mono { x: 21; y: 196; text: root.hay ? root.tiempo(root.e.posicion) : "—"; color: Pal.apagado }
        Mono { anchors.right: parent.right; anchors.rightMargin: 21; y: 196; text: root.hay ? root.tiempo(root.e.duracion) : "—"; color: Pal.apagado }

        // Controles
        Conmutador { x: 81; y: 229; trazo: "M16 4h5v5M4 20L21 4M21 15v5h-5M15 15l6 5M4 4l5 5"
            activo: root.e.aleatorio === true; disponible: root.hay && root.e.aleatorio !== undefined && root.e.aleatorio !== null
            onPulsado: root.orden("aleatorio " + root.e.bus) }
        Boton { x: 130; y: 221; trazo: "M19 5L8 12l11 7zM5 5v14"; disponible: root.hay && root.e.puedeAnt; onPulsado: root.orden("accion " + root.e.bus + " Previous") }
        // Reproducir / pausa
        Item {
            x: 188; y: 217; width: 64; height: 44
            opacity: root.hay ? 1 : 0.35
            Shape2 { }
            Linea { anchors.centerIn: parent; lado: 16; color: Pal.base; trazo: 2.4
                d: root.sonando ? "M8 5v14M16 5v14" : "M7 4l13 8-13 8z"; relleno: root.sonando ? "transparent" : Pal.base }
            MouseArea { anchors.fill: parent; enabled: root.hay; cursorShape: Qt.PointingHandCursor; onClicked: root.orden("accion " + root.e.bus + " PlayPause") }
        }
        Boton { x: 266; y: 221; trazo: "M5 5l11 7-11 7zM19 5v14"; disponible: root.hay && root.e.puedeSig; onPulsado: root.orden("accion " + root.e.bus + " Next") }
        Conmutador { x: 335; y: 229; trazo: "M17 2l4 4-4 4M3 11V9a3 3 0 0 1 3-3h15M7 22l-4-4 4-4M21 13v2a3 3 0 0 1-3 3H3"
            activo: root.e.repetir === "Playlist" || root.e.repetir === "Track"
            disponible: root.hay && !!root.e.repetir
            onPulsado: root.orden("repetir " + root.e.bus) }

        Rectangle { x: 1; y: 277; width: 438; height: 1; color: Pal.linea }

        // Cola
        Mono { x: 21; y: 288; text: "COLA"; color: Pal.apagado; tracking: 3 }
        Mono { anchors.right: parent.right; anchors.rightMargin: 21; y: 288; color: Pal.medio; tracking: 3
            text: {
                if (!root.cola) return ""
                var t = 0; for (var i = 0; i < root.cola.length; i++) t += root.cola[i].duracion
                var n = root.cola.length
                return (n < 10 ? "0" : "") + n + " PISTAS · " + Math.round(t / 60000000) + " MIN"
            }
        }
        Column {
            x: 1; y: 309; width: 438
            Repeater {
                model: root.cola ? root.cola.slice(0, 5) : (root.hay && root.e.titulo ? [{ titulo: root.e.titulo, duracion: root.e.duracion, actual: true, id: "" }] : [])
                FilaCola { indice: index; pista: modelData }
            }
        }
        Mono {
            x: 21; y: root.cola ? 340 : (root.hay ? 350 : 330); width: 398; wrapMode: Text.Wrap; color: Pal.anclado; tracking: 1.2; font.pixelSize: 10
            visible: !root.cola || root.cola.length === 0
            text: !root.hay ? "[ NINGÚN REPRODUCTOR ABIERTO ]" : "[ ESTE REPRODUCTOR NO EXPONE SU COLA ]"
        }
        }
    }

    component Shape2: Shape {
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: 0; strokeColor: "transparent"; fillColor: Rgb.neon; PathSvg { path: "M16 0H64L48 44H0Z" } }
    }

    component Boton: Item {
        id: b; property string trazo; property bool disponible: false; signal pulsado()
        width: 44; height: 36
        Rectangle { anchors.fill: parent; color: "transparent"; border.color: b.disponible ? Pal.medio : Pal.linea; border.width: 1.2; antialiasing: true }
        Linea { anchors.centerIn: parent; lado: 14; d: b.trazo; color: b.disponible ? Pal.texto2 : Pal.anclado }
        MouseArea { anchors.fill: parent; enabled: b.disponible; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }
    component Conmutador: Item {
        id: c; property string trazo; property bool activo: false; property bool disponible: false; signal pulsado()
        width: 20; height: 20
        Linea { anchors.centerIn: parent; lado: 12; d: c.trazo; color: !c.disponible ? Pal.anclado : (c.activo ? Rgb.neon : Pal.apagado) }
        MouseArea { anchors.fill: parent; anchors.margins: -6; enabled: c.disponible; cursorShape: Qt.PointingHandCursor; onClicked: c.pulsado() }
    }
    component FilaCola: Item {
        id: fc; property int indice: 0; property var pista: ({})
        width: 438; height: 30
        readonly property bool actual: pista.actual === true
        Rectangle { anchors.fill: parent; color: Rgb.oscuro; visible: fc.actual }
        Rectangle { width: 3; height: parent.height; color: Rgb.neon; visible: fc.actual }
        Mono { x: 20; anchors.verticalCenter: parent.verticalCenter; tracking: 0.5; font.pixelSize: 12
            text: fc.actual ? "▶" : ((fc.indice + 1 < 10 ? "0" : "") + (fc.indice + 1))
            color: fc.actual ? Rgb.neon : Pal.anclado }
        Mono { x: 49; width: 320; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; tracking: 0.3; font.pixelSize: 12
            text: fc.pista.titulo || "—"; color: fc.actual ? Rgb.neon : Pal.texto2 }
        Mono { anchors.right: parent.right; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter; tracking: 0.3; font.pixelSize: 12
            text: root.tiempo(fc.pista.duracion); color: fc.actual ? Rgb.neon : Pal.apagado }
        MouseArea { anchors.fill: parent; enabled: !!fc.pista.id && root.cola !== null && !fc.actual; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.orden("ir " + root.e.bus + " '" + fc.pista.id + "'") }
    }
}

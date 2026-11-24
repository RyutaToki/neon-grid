import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.taskmanager as TM
import "comun"
import "comun/Pal.js" as Pal

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    // Mide lo que ocupan el logo y las pestañas: el centro del panel queda para la isla (org.neongrid.isla).
    readonly property int anchoContenido: Math.ceil((198 + 260 + Math.max(0, vd.numberOfDesktops - 1) * ((compactas ? 64 : 197) + 9) + 24) * Pal.escalaBarra)
    Layout.fillWidth: false; Layout.fillHeight: true
    Layout.minimumWidth: anchoContenido; Layout.preferredWidth: anchoContenido

    TM.VirtualDesktopInfo { id: vd }
    readonly property var glifos: ["壱", "弐", "参", "肆", "伍", "陸", "漆", "捌", "玖"]
    // Con muchos entornos, los que no están activos muestran solo su símbolo.
    readonly property bool compactas: vd.numberOfDesktops > 4

    fullRepresentation: Item {
        Layout.fillWidth: false; Layout.fillHeight: true
        Layout.minimumWidth: root.anchoContenido; Layout.preferredWidth: root.anchoContenido
        id: lienzo
        // Coordenadas absolutas dentro del panel: anula el margen que Plasma añade al applet.
        property real ox: 0; property real oy: 0
        function medir() { var p = lienzo.mapToItem(null, 0, 0); ox += p.x; oy += p.y }
        Component.onCompleted: medir()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: lienzo.medir() }
        transform: Translate { x: -lienzo.ox; y: -lienzo.oy }
        // Fondo y línea de toda la barra: se extiende por debajo de la bandeja y del reloj.
        Rectangle { x: 0; y: 0; width: 4000; height: 1; color: Pal.linea }

        Item {
        transformOrigin: Item.TopLeft; scale: Pal.escalaBarra
        // Logo hexagonal
        Shape {
            x: 22; y: 16; width: 30; height: 31
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeWidth: 0; strokeColor: "transparent"; fillColor: Rgb.neon
                PathSvg { path: "M7.5 0H22.5L30 15.5L22.5 31H7.5L0 15.5Z" } }
            layer.enabled: true; layer.effect: Brillo { radio: 0.25 }
        }
        Text { x: 64; y: 13; text: "ESTACIÓN"; color: Pal.texto
            font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 16; font.letterSpacing: 3.2 }
        Mono { x: 64; y: 33; text: "電脳端末"; color: Pal.medio; tracking: 3
            font.family: Pal.cjk; font.pixelSize: 12 }

        Row {
            x: 198; y: 9; spacing: 9
            Repeater {
                model: vd.numberOfDesktops
                Pestana { height: 46; indice: index; glifo: root.glifos[index] || String(index + 1) }
            }
        }
        }
    }

    component Pestana: Item {
        id: p
        property int indice: 0
        property string glifo: ""
        width: activa ? 260 : (root.compactas ? 64 : 197)
        readonly property string idEscritorio: vd.desktopIds[indice] !== undefined ? vd.desktopIds[indice] : ""
        readonly property bool activa: idEscritorio !== "" && vd.currentDesktop === idEscritorio
        readonly property string nombre: vd.desktopNames[indice] !== undefined ? vd.desktopNames[indice] : ("ENTORNO " + (indice + 1))

        TM.TasksModel {
            id: ventanas
            groupMode: TM.TasksModel.GroupDisabled
            filterByVirtualDesktop: true
            virtualDesktop: p.idEscritorio
            filterHidden: false
        }

        Chaflan {
            anchors.fill: parent
            tr: 14; bl: 14
            relleno: p.activa ? Rgb.oscuro : "transparent"
            borde: p.activa ? Rgb.neon : Pal.linea
            diagonales: p.activa
            layer.enabled: p.activa
            layer.effect: Brillo { radio: 0.35 }
        }
        Text {
            x: 17; y: 0; height: parent.height; verticalAlignment: Text.AlignVCenter
            text: p.glifo
            color: p.activa ? Rgb.neon : Pal.medio
            font.family: Pal.cjk; font.pixelSize: 29
        }
        Text {
            visible: p.activa || !root.compactas
            x: 62; y: 6; text: p.nombre.toUpperCase()
            color: p.activa ? Pal.texto : Pal.texto2
            font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 15; font.letterSpacing: 2.4
        }
        Mono {
            visible: p.activa || !root.compactas
            x: 62; y: 26
            text: p.activa ? "● ACTIVO · " + ventanas.count + (ventanas.count === 1 ? " VENTANA" : " VENTANAS") : "○ EN ESPERA"
            color: p.activa ? Rgb.neon : Pal.apagado
            font.pixelSize: 12
            tracking: 1.4
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: if (p.idEscritorio !== "") vd.requestActivate(p.idEscritorio)
        }
    }
}

// Previsualización de las ventanas abiertas de un acceso del dock.
import QtQuick
import org.kde.pipewire as PipeWire
import org.kde.taskmanager as TM
import "comun"
import "comun/Pal.js" as Pal

Item {
    id: p
    property var lista: []       // [{uuid, titulo, minimizada, fila}]
    property int total: 0        // ventanas abiertas, aunque aún no se pinten
    signal elegida(int fila)
    signal cerrada(string uuid)  // clic con la rueda del ratón
    readonly property int ancho: 272
    readonly property int alto: 190
    readonly property int visibles: Math.max(1, Math.min(total, 3))
    implicitWidth: visibles * ancho + (visibles - 1) * 8
    implicitHeight: alto
    BordeTooltip {}     // tapa el borde rojo fijo del tema con el RGB

    Row {
        spacing: 8
        Repeater {
            model: p.lista.slice(0, 3)
            Item {
                id: tarjeta
                width: p.ancho; height: p.alto
                readonly property bool sinImagen: !vista.visible
                Chaflan { anchors.fill: parent; tr: 10; bl: 10; relleno: Pal.panel
                    borde: toque.containsMouse ? Rgb.neon : Pal.medio; diagonales: toque.containsMouse }
                TM.ScreencastingRequest { id: pedido; uuid: modelData.minimizada ? "" : modelData.uuid }
                Rectangle { x: 8; y: 8; width: parent.width - 16; height: 146; color: Pal.base }
                PipeWire.PipeWireSourceItem {
                    id: vista
                    x: 8; y: 8; width: parent.width - 16; height: 146
                    nodeId: pedido.nodeId
                    visible: nodeId > 0 && !modelData.minimizada
                }
                Mono { anchors.centerIn: parent; anchors.verticalCenterOffset: -14; visible: tarjeta.sinImagen
                    text: modelData.minimizada ? "[ MINIMIZADA ]" : "[ SIN VISTA PREVIA ]"; color: Pal.anclado; tracking: 1.4 }
                Mono {
                    x: 10; y: 163; width: parent.width - 20; elide: Text.ElideRight; tracking: 0.4
                    text: modelData.titulo; color: toque.containsMouse ? Rgb.neon : Pal.texto2
                }
                MouseArea { id: toque; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    onClicked: (raton) => {
                        if (raton.button === Qt.MiddleButton) p.cerrada(modelData.uuid)
                        else p.elegida(modelData.fila)
                    } }
            }
        }
    }
}

// Borde RGB para el contenido de un tooltip de Plasma: se pinta encima del borde fijo del tema (widgets/tooltip.svg),
// ocupando toda la ventana del tooltip aunque el contenido vaya dentro de sus márgenes.
import QtQuick
import QtQuick.Window

Rectangle {
    id: b
    property Item contenido: parent
    property real grosor: 1
    z: 1000
    color: "transparent"
    border.color: Rgb.neon
    border.width: grosor
    property point o: Qt.point(0, 0)
    function recolocar() { if (contenido && contenido.Window.window) o = contenido.mapToItem(null, 0, 0) }
    x: -o.x; y: -o.y
    width: contenido && contenido.Window.window ? contenido.Window.width : 0
    height: contenido && contenido.Window.window ? contenido.Window.height : 0
    onWidthChanged: recolocar()
    onHeightChanged: recolocar()
    Connections { target: b.contenido; function onWidthChanged() { b.recolocar() } function onHeightChanged() { b.recolocar() } }
    Component.onCompleted: recolocar()
    Timer { interval: 250; repeat: true; running: b.visible && b.width > 0; onTriggered: b.recolocar() }
}

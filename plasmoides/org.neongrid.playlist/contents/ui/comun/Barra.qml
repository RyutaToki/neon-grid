// Barra de 20 segmentos inclinados (≈ -24°).
import QtQuick
import "Pal.js" as Pal
Item {
    id: b
    property real valor: 0
    property int segmentos: 20
    property color lleno: Rgb.neon
    property color vacio: Rgb.oscuro
    implicitHeight: 7
    readonly property real paso: width / segmentos
    readonly property int activos: Math.round(Math.max(0, Math.min(1, valor)) * segmentos)
    Repeater {
        model: b.segmentos
        Rectangle {
            x: index * b.paso
            width: b.paso - 3; height: b.height
            antialiasing: true
            color: index < b.activos ? b.lleno : b.vacio
            transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -0.445, 0, 0.445 * b.height, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
        }
    }
}

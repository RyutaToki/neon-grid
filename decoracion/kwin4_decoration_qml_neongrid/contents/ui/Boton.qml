// Botón de la barra de título: mismo dibujo que los SVG de la decoración Aurorae NeonGrid (caja de 64×64).
import QtQuick
import QtQuick.Shapes
import org.kde.kwin.decoration

DecorationButton {
    id: b
    property string trazo: ""
    property string trazoAlterno: ""      // p. ej. restaurar cuando está maximizada
    property bool alterno: false
    property color neon
    property color oscuro
    width: 28; height: 28
    readonly property color tinta: !b.enabled ? "#2E2E2E"
        : b.pressed ? "#0A0A0A"
        : (b.hovered || b.toggled) ? b.neon
        : decoration.client.active ? "#C8C8C8" : "#6E6E6E"
    Rectangle {
        anchors.fill: parent
        visible: b.enabled && (b.hovered || b.pressed)
        color: b.pressed ? b.neon : b.oscuro
    }
    Shape {
        width: 64; height: 64
        transformOrigin: Item.TopLeft
        scale: b.width / 64
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: b.tinta; strokeWidth: 3; fillColor: "transparent"
            capStyle: ShapePath.FlatCap; joinStyle: ShapePath.MiterJoin
            PathSvg { path: b.alterno && b.trazoAlterno ? b.trazoAlterno : b.trazo }
        }
    }
}

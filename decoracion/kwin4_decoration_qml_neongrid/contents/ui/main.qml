// Decoración NeonGrid en QML: igual que la Aurorae NeonGrid, pero el neón de la ventana activa recorre el arcoíris
// con el mismo ciclo (20 s, reloj del sistema) que Rgb.qml de los widgets. Las inactivas quedan en gris y no se animan.
import QtQuick
import org.kde.kwin.decoration

Decoration {
    id: root
    alpha: false

    readonly property int alto: 34
    readonly property bool activa: decoration.client.active
    readonly property bool max: decoration.client.maximized
    // tono del arcoíris, sincronizado con los widgets
    readonly property int periodo: 20000
    property real tono: (Date.now() % periodo) / periodo
    readonly property color base: "#FF1F26"
    readonly property color neon: Qt.hsva(tono, base.hsvSaturation, base.hsvValue, 1)
    readonly property color oscuro: Qt.hsva(tono, 0.75, 0.16, 1)
    readonly property color trazo: activa ? neon : "#2E2E2E"
    Timer {
        interval: 100; repeat: true; running: root.activa
        onTriggered: root.tono = (Date.now() % root.periodo) / root.periodo
    }

    DecorationOptions { id: options; deco: decoration }

    Rectangle { anchors.fill: parent; color: "#0F0F0F" }

    // Pestaña inclinada de la izquierda, bajo el icono
    Canvas {
        id: pestana
        x: 0; y: 0; width: 50; height: root.alto
        property color tinta: root.activa ? root.neon : "#8C8C8C"
        onTintaChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset()
            c.fillStyle = tinta
            c.beginPath(); c.moveTo(0, 0); c.lineTo(50, 0); c.lineTo(36, height); c.lineTo(0, height); c.closePath(); c.fill()
        }
    }
    // Líneas: arriba, separación del título, lados y abajo
    Rectangle { visible: !root.max; x: 0; y: 0; width: parent.width; height: 1; color: root.trazo }
    Rectangle { x: 50; y: root.alto - 1; width: parent.width - 50; height: 1; color: "#2E2E2E" }
    Rectangle { visible: !root.max; x: 0; y: 0; width: 1; height: parent.height; color: root.trazo }
    Rectangle { visible: !root.max; x: parent.width - 1; y: 0; width: 1; height: parent.height; color: root.trazo }
    Rectangle { visible: !root.max; x: 0; y: parent.height - 1; width: parent.width; height: 1; color: root.trazo }

    Item {
        id: barra
        x: 0; y: 0; width: parent.width; height: root.alto
        ButtonGroup {
            id: izquierda
            x: 6; y: 3; spacing: 2; explicitSpacer: 8
            buttons: options.titleButtonsLeft
            menuButton: menu; closeButton: cerrar; maximizeButton: maximizar; minimizeButton: minimizar
            keepAboveButton: encima; keepBelowButton: debajo; helpButton: ayuda; shadeButton: enrollar; allDesktopsButton: todos
            appMenuButton: menu
        }
        Text {
            anchors { left: izquierda.right; leftMargin: 26; right: derecha.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            text: decoration.client.caption; textFormat: Text.PlainText
            font: options.titleFont; elide: Text.ElideRight
            color: root.activa ? root.neon : "#9A9A9A"
            renderType: Text.NativeRendering
        }
        ButtonGroup {
            id: derecha
            anchors.right: parent.right; anchors.rightMargin: 4; y: 3; spacing: 2; explicitSpacer: 8
            buttons: options.titleButtonsRight
            menuButton: menu; closeButton: cerrar; maximizeButton: maximizar; minimizeButton: minimizar
            keepAboveButton: encima; keepBelowButton: debajo; helpButton: ayuda; shadeButton: enrollar; allDesktopsButton: todos
            appMenuButton: menu
        }
        Component.onCompleted: decoration.installTitleItem(barra)
    }

    Component { id: menu; MenuButton { width: 28; height: 28 } }
    Component { id: cerrar; Boton { buttonType: DecorationOptions.DecorationButtonClose; neon: root.neon; oscuro: root.oscuro
        trazo: "M20 20L44 44M44 20L20 44" } }
    Component { id: maximizar; Boton { buttonType: DecorationOptions.DecorationButtonMaximizeRestore; neon: root.neon; oscuro: root.oscuro
        trazo: "M20 20H44V44H20Z"; trazoAlterno: "M26 26V18H46V38H38M18 26H38V46H18Z"; alterno: root.max } }
    Component { id: minimizar; Boton { buttonType: DecorationOptions.DecorationButtonMinimize; neon: root.neon; oscuro: root.oscuro
        trazo: "M20 42H44" } }
    Component { id: encima; Boton { buttonType: DecorationOptions.DecorationButtonKeepAbove; neon: root.neon; oscuro: root.oscuro
        trazo: "M20 40L32 26L44 40" } }
    Component { id: debajo; Boton { buttonType: DecorationOptions.DecorationButtonKeepBelow; neon: root.neon; oscuro: root.oscuro
        trazo: "M20 26L32 40L44 26" } }
    Component { id: ayuda; Boton { buttonType: DecorationOptions.DecorationButtonQuickHelp; neon: root.neon; oscuro: root.oscuro
        trazo: "M24 26Q24 18 32 18T40 26Q40 32 32 34V38M32 44V47" } }
    Component { id: enrollar; Boton { buttonType: DecorationOptions.DecorationButtonShade; neon: root.neon; oscuro: root.oscuro
        trazo: "M20 26H44M20 38H44" } }
    Component { id: todos; Boton { buttonType: DecorationOptions.DecorationButtonOnAllDesktops; neon: root.neon; oscuro: root.oscuro
        trazo: "M32 20V44M20 32H44" } }

    Component.onCompleted: {
        borders.setBorders(1)
        borders.setTitle(root.alto)
        maximizedBorders.setBorders(0)
        maximizedBorders.setTitle(root.alto)
        extendedBorders.setAllBorders(4)     // margen invisible para redimensionar con bordes de 1 px
    }
}

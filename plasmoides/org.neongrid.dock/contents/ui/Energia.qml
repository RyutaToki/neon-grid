// Diálogo de energía. Flechas para elegir, Intro para aceptar, Esc o clic fuera para cancelar.
// CANCELAR empieza seleccionado para que un Intro sin querer no apague el equipo.
import QtQuick
import QtQuick.Window
import QtQuick.Shapes
import "comun"
import "comun/Pal.js" as Pal
import "Iconos.js" as Iconos

Window {
    id: v
    visible: true
    // KWin ignora la pantalla pedida si la ventana nace a pantalla completa y usa la activa.
    // Por eso nace diminuta y pide la pantalla completa ya mapeada, en el conector que indica el script.
    width: 2; height: 2
    property bool colocada: false
    function colocar() {
        if (colocada) return
        colocada = true
        var a = Qt.application.arguments, s = Qt.application.screens
        for (var i = 0; i < s.length; i++) if (s[i].name === a[a.length - 1]) screen = s[i]
        visibility = Window.FullScreen
    }
    onActiveChanged: if (active) colocar()
    Timer { interval: 400; running: true; onTriggered: v.colocar() }   // por si KWin no le da el foco
    flags: Qt.FramelessWindowHint
    title: "ESTACIÓN · Energía"
    color: "transparent"

    readonly property real k: height / 1080
    readonly property var opciones: [
        { id: "APAGAR", texto: "APAGAR", d: Iconos.trazos.apagar },
        { id: "REINICIAR", texto: "REINICIAR", d: "M20 12a8 8 0 1 1-2.400-5.700M20 3v5h-5" },
        { id: "CANCELAR", texto: "CANCELAR", d: "M6 6l12 12M18 6L6 18" }
    ]
    property int sel: 2

    function aceptar(i) {
        if (opciones[i].id !== "CANCELAR") console.warn("NEONENERGIA:" + opciones[i].id)
        Qt.quit()
    }

    Rectangle { anchors.fill: parent; color: Pal.base; opacity: 0.82 }
    MouseArea { anchors.fill: parent; onClicked: Qt.quit() }

    Item {
        id: caja
        anchors.centerIn: parent
        width: 620 * v.k; height: 300 * v.k
        focus: true
        Component.onCompleted: forceActiveFocus()
        Keys.onLeftPressed: v.sel = (v.sel + 2) % 3
        Keys.onRightPressed: v.sel = (v.sel + 1) % 3
        Keys.onTabPressed: v.sel = (v.sel + 1) % 3
        Keys.onReturnPressed: v.aceptar(v.sel)
        Keys.onEnterPressed: v.aceptar(v.sel)
        Keys.onSpacePressed: v.aceptar(v.sel)
        Keys.onEscapePressed: Qt.quit()

        // Los clics dentro de la caja no cancelan
        MouseArea { anchors.fill: parent }

        Chaflan {
            anchors.fill: parent; tr: 22 * v.k; bl: 22 * v.k; grosor: 2
            relleno: Pal.panel; borde: Rgb.neon
            layer.enabled: true; layer.effect: Brillo { radio: 0.45 }
        }
        Text { id: tit; x: 36 * v.k; y: 30 * v.k; text: "ENERGÍA"; color: Pal.texto
            font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 26 * v.k; font.letterSpacing: 6 * v.k }
        Text { anchors.left: tit.right; anchors.leftMargin: 14 * v.k; anchors.baseline: tit.baseline; text: "電源"; color: Pal.medio
            font.family: Pal.cjk; font.pixelSize: 16 * v.k }
        Mono { x: 36 * v.k; y: 68 * v.k; text: "// ¿QUÉ QUIERES HACER?"; color: Rgb.neon; font.pixelSize: 12 * v.k; tracking: 2.4 * v.k }
        Rectangle { x: 2; y: 96 * v.k; width: parent.width - 4; height: 1; color: Pal.linea }

        Row {
            x: 36 * v.k; y: 116 * v.k; spacing: 14 * v.k
            Repeater {
                model: v.opciones
                Item {
                    id: bot
                    required property var modelData
                    required property int index
                    readonly property bool marcado: v.sel === index
                    width: 172 * v.k; height: 112 * v.k
                    Chaflan {
                        anchors.fill: parent; tr: 14 * v.k; bl: 14 * v.k; grosor: bot.marcado ? 2 : 1
                        relleno: bot.marcado ? Rgb.neon : "transparent"
                        borde: bot.marcado ? Rgb.neon : Pal.medio
                        diagonales: bot.marcado
                    }
                    Linea { anchors.horizontalCenter: parent.horizontalCenter; y: 22 * v.k; lado: 34 * v.k; trazo: 2.2 * v.k
                        d: bot.modelData.d; color: bot.marcado ? Pal.base : Pal.texto2 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: 72 * v.k; text: bot.modelData.texto
                        color: bot.marcado ? Pal.base : Pal.texto2; font.family: Pal.titulo; font.weight: Font.Black
                        font.pixelSize: 14 * v.k; font.letterSpacing: 2.4 * v.k }
                    MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: v.sel = bot.index; onClicked: v.aceptar(bot.index) }
                }
            }
        }
        Mono { anchors.horizontalCenter: parent.horizontalCenter; y: 256 * v.k; color: Pal.apagado; font.pixelSize: 11 * v.k; tracking: 2 * v.k
            text: "◀ ▶ ELEGIR   ·   INTRO / Ⓐ ACEPTAR   ·   ESC / Ⓑ CANCELAR" }
    }
    Shortcut { sequence: "Esc"; onActivated: Qt.quit() }
}

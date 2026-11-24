// Juegos a pantalla completa: carrusel hasta 6 juegos; desde 7, cuadrícula de 3 columnas que llena la pantalla.
// Flechas o rueda para moverse, Intro para lanzar, Esc para salir.
import QtQuick
import QtQuick.Window
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import "comun"
import "comun/Pal.js" as Pal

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
    title: "ESTACIÓN · Juegos"
    color: "transparent"

    property var juegos: []
    readonly property real k: height / 1080
    readonly property bool cuadricula: juegos.length > 6
    readonly property int indice: cuadricula ? rejilla.currentIndex : vista.currentIndex
    readonly property var actual: juegos.length && indice >= 0 ? juegos[indice] : null

    function salir(texto) { if (texto) console.warn("NEONHUB:" + texto); Qt.quit() }
    function lanzar() { if (juegos.length && indice >= 0) salir(String(indice)) }

    Component.onCompleted: {
        var a = Qt.application.arguments, x = new XMLHttpRequest()
        x.open("GET", "file://" + a[a.length - 2], false); x.send()
        try { juegos = JSON.parse(x.responseText) } catch (e) { juegos = [] }
        if (cuadricula) rejilla.forceActiveFocus(); else vista.forceActiveFocus()
    }

    Rectangle { anchors.fill: parent; color: Pal.base; opacity: 0.9 }
    MouseArea { anchors.fill: parent; onClicked: v.salir("") }

    // Cabecera
    Item {
        x: 48 * v.k; y: 36 * v.k; width: 600 * v.k; height: 60 * v.k
        Text { id: cab; text: "JUEGOS"; color: Pal.texto; font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 30 * v.k; font.letterSpacing: 7 * v.k }
        Text { anchors.left: cab.right; anchors.leftMargin: 16 * v.k; anchors.baseline: cab.baseline; text: "遊戯"; color: Pal.medio; font.family: Pal.cjk; font.pixelSize: 18 * v.k }
        Mono { y: 40 * v.k; font.pixelSize: 12 * v.k; color: Rgb.neon; tracking: 2.4 * v.k
            text: "// " + (v.juegos.length < 10 ? "0" : "") + v.juegos.length + (v.juegos.length === 1 ? " INSTALADO" : " INSTALADOS") }
    }
    // Cerrar
    Item {
        anchors.right: parent.right; anchors.rightMargin: 48 * v.k; y: 36 * v.k; width: 130 * v.k; height: 40 * v.k
        Chaflan { anchors.fill: parent; tr: 8; bl: 8; relleno: Pal.panel; borde: cierre.containsMouse ? Rgb.neon : Pal.medio; diagonales: false }
        Mono { anchors.centerIn: parent; text: "✕ CERRAR"; font.pixelSize: 12 * v.k; color: cierre.containsMouse ? Rgb.neon : Pal.texto2 }
        MouseArea { id: cierre; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: v.salir("") }
    }

    // Carátula de un juego (la usan el carrusel y la cuadrícula)
    component Caratula: Item {
        id: c
        property var juego
        property bool central: false
        readonly property real f: width / (340 * v.k)    // escala respecto a la ficha del carrusel
        readonly property real chaf: 18 * v.k * f
        Rectangle { anchors.fill: parent; anchors.margins: 1; color: Pal.panel }
        Image {
            id: portada; anchors.fill: parent; anchors.margins: 2
            source: c.juego.caratula ? "file://" + c.juego.caratula : ""
            fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(680, 1020); cache: true
        }
        // Sin carátula: icono de la aplicación o símbolo, y el nombre
        Column {
            visible: portada.status !== Image.Ready
            anchors.centerIn: parent; spacing: 18 * v.k * c.f; width: parent.width - 40 * v.k
            Kirigami.Icon { visible: !!c.juego.icono; source: c.juego.icono; width: 128 * v.k * c.f; height: width; anchors.horizontalCenter: parent.horizontalCenter }
            Text { visible: !c.juego.icono; text: "遊"; color: Pal.medio; font.family: Pal.cjk; font.pixelSize: 110 * v.k * c.f; anchors.horizontalCenter: parent.horizontalCenter }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: c.juego.nombre; color: Pal.texto2
                font.family: Pal.titulo; font.weight: Font.Bold; font.pixelSize: 22 * v.k * c.f }
        }
        Chaflan { anchors.fill: parent; tr: c.chaf; bl: c.chaf; grosor: c.central ? 2 : 1
            borde: c.central ? Rgb.neon : Pal.medio; diagonales: c.central
            layer.enabled: c.central; layer.effect: Brillo { radio: 0.5 } }
        // Esquinas recortadas sobre la imagen
        Shape {
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeWidth: 0; strokeColor: "transparent"; fillColor: Pal.base
                PathSvg { path: "M" + (c.width - c.chaf) + " 0H" + c.width + "V" + (c.chaf) + "ZM0 " + (c.height - c.chaf) + "L" + (c.chaf) + " " + c.height + "H0Z" } }
        }
    }

    // Ficha horizontal de la cuadrícula: fondo «hero» de Steam con el logo; si no, la cabecera, la carátula o el icono
    component Ancha: Item {
        id: a
        property var juego
        property bool central: false
        readonly property bool conLogo: !!juego.fondo && !!juego.logo
        readonly property string imagen: conLogo ? juego.fondo : (juego.cabecera || juego.fondo || juego.caratula || "")
        readonly property real chaf: 16 * v.k
        Rectangle { anchors.fill: parent; anchors.margins: 1; color: Pal.panel }
        Image {
            id: fondoA; anchors.fill: parent; anchors.margins: 2
            source: a.imagen ? "file://" + a.imagen : ""
            fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 1280; cache: true
        }
        Rectangle {   // oscurece abajo para que el logo destaque
            visible: a.conLogo; anchors.fill: fondoA
            gradient: Gradient { GradientStop { position: 0.3; color: "transparent" } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.55) } }
        }
        Image {
            visible: a.conLogo; anchors.centerIn: parent; width: parent.width * 0.62; height: parent.height * 0.55
            source: a.conLogo ? "file://" + a.juego.logo : ""
            fillMode: Image.PreserveAspectFit; asynchronous: true; sourceSize.width: 800; cache: true
        }
        Column {
            visible: fondoA.status !== Image.Ready
            anchors.centerIn: parent; spacing: 12 * v.k; width: parent.width - 40 * v.k
            Kirigami.Icon { visible: !!a.juego.icono; source: a.juego.icono; width: 96 * v.k; height: width; anchors.horizontalCenter: parent.horizontalCenter }
            Text { visible: !a.juego.icono; text: "遊"; color: Pal.medio; font.family: Pal.cjk; font.pixelSize: 80 * v.k; anchors.horizontalCenter: parent.horizontalCenter }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: a.juego.nombre; color: Pal.texto2
                font.family: Pal.titulo; font.weight: Font.Bold; font.pixelSize: 22 * v.k }
        }
        Chaflan { anchors.fill: parent; tr: a.chaf; bl: a.chaf; grosor: a.central ? 2 : 1
            borde: a.central ? Rgb.neon : Pal.medio; diagonales: a.central
            layer.enabled: a.central; layer.effect: Brillo { radio: 0.5 } }
        Shape {
            anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeWidth: 0; strokeColor: "transparent"; fillColor: Pal.base
                PathSvg { path: "M" + (a.width - a.chaf) + " 0H" + a.width + "V" + a.chaf + "ZM0 " + (a.height - a.chaf) + "L" + a.chaf + " " + a.height + "H0Z" } }
        }
    }

    // Carrusel (hasta 6 juegos)
    PathView {
        id: vista
        visible: v.juegos.length > 0 && !v.cuadricula
        x: 0; y: 130 * v.k; width: v.width; height: 560 * v.k
        model: v.cuadricula ? [] : v.juegos
        focus: !v.cuadricula
        interactive: count > 1
        pathItemCount: Math.min(7, count % 2 ? count : count + 1)
        preferredHighlightBegin: 0.5; preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange
        highlightMoveDuration: 220
        snapMode: PathView.SnapToItem
        // elige al mover el ratón (no cuando el carrusel gira bajo él); espera a que acabe el giro para no encadenar saltos
        property point ultimo: Qt.point(-1, -1)
        Timer { id: girando; interval: vista.highlightMoveDuration + 60 }
        function raton(p, i) {
            if (p.x === ultimo.x && p.y === ultimo.y) return
            ultimo = p
            if (i === currentIndex || girando.running) return
            currentIndex = i; girando.restart()
        }
        Keys.onLeftPressed: decrementCurrentIndex()
        Keys.onRightPressed: incrementCurrentIndex()
        Keys.onReturnPressed: v.lanzar()
        Keys.onEnterPressed: v.lanzar()
        Keys.onSpacePressed: v.lanzar()
        Keys.onEscapePressed: v.salir("")
        WheelHandler { onWheel: (ev) => { if (ev.angleDelta.y + ev.angleDelta.x > 0) vista.decrementCurrentIndex(); else vista.incrementCurrentIndex() } }
        path: Path {
            startX: -v.width * 0.1; startY: vista.height / 2
            PathAttribute { name: "esc"; value: 0.55 }
            PathAttribute { name: "op"; value: 0.15 }
            PathAttribute { name: "cap"; value: 0 }
            PathLine { x: v.width * 0.5; y: vista.height / 2 }
            PathAttribute { name: "esc"; value: 1 }
            PathAttribute { name: "op"; value: 1 }
            PathAttribute { name: "cap"; value: 100 }
            PathLine { x: v.width * 1.1; y: vista.height / 2 }
            PathAttribute { name: "esc"; value: 0.55 }
            PathAttribute { name: "op"; value: 0.15 }
            PathAttribute { name: "cap"; value: 0 }
        }
        delegate: Item {
            id: ficha
            required property var modelData
            required property int index
            readonly property bool central: PathView.isCurrentItem
            width: 340 * v.k; height: 510 * v.k
            scale: PathView.esc === undefined ? 1 : PathView.esc
            opacity: PathView.op === undefined ? 1 : PathView.op
            z: PathView.cap === undefined ? 0 : PathView.cap

            Caratula { anchors.fill: parent; juego: ficha.modelData; central: ficha.central }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                hoverEnabled: true
                onPositionChanged: (m) => vista.raton(mapToGlobal(m.x, m.y), ficha.index)
                onClicked: { vista.currentIndex = ficha.index; v.lanzar() }
            }
        }
    }

    // Cuadrícula de 3 columnas (7 juegos o más)
    GridView {
        id: rejilla
        visible: v.cuadricula
        enabled: v.cuadricula
        model: v.cuadricula ? v.juegos : []
        // de la cabecera a la barra inferior y de margen a margen: 3 columnas y 3 filas visibles
        x: 40 * v.k; y: 116 * v.k
        width: v.width - 104 * v.k; height: v.height - y - 112 * v.k
        cellWidth: width / 3; cellHeight: height / 3
        clip: true
        focus: v.cuadricula
        keyNavigationWraps: true
        boundsBehavior: Flickable.StopAtBounds
        // desplazamiento suave hasta la fila elegida (el seguimiento propio del GridView salta de golpe)
        highlightFollowsCurrentItem: false
        cacheBuffer: height * 2          // las filas de abajo ya están creadas y con la imagen cargada
        onCurrentIndexChanged: { if (!porRaton) mostrar(currentIndex); porRaton = false }
        property point ultimo: Qt.point(-1, -1)
        property bool porRaton: false
        function raton(p, i) {
            if (p.x === ultimo.x && p.y === ultimo.y) return
            ultimo = p
            if (i === currentIndex) return
            porRaton = true; currentIndex = i
        }
        function mostrar(i) {
            if (i < 0) return
            var arriba = originY + Math.floor(i / 3) * cellHeight, destino = desliza.running ? desliza.to : contentY
            if (arriba < destino) destino = arriba
            else if (arriba + cellHeight > destino + height) destino = arriba + cellHeight - height
            else return
            desliza.stop(); desliza.from = contentY; desliza.to = destino; desliza.start()
        }
        NumberAnimation { id: desliza; target: rejilla; property: "contentY"; duration: 280; easing.type: Easing.OutCubic }
        onMovementStarted: desliza.stop()   // la rueda o arrastrar con el ratón mandan sobre la animación
        Keys.onReturnPressed: v.lanzar()
        Keys.onEnterPressed: v.lanzar()
        Keys.onSpacePressed: v.lanzar()
        Keys.onEscapePressed: v.salir("")
        delegate: Item {
            id: celda
            required property var modelData
            required property int index
            readonly property bool central: GridView.isCurrentItem
            width: rejilla.cellWidth; height: rejilla.cellHeight
            Ancha {
                anchors.fill: parent; anchors.margins: 12 * v.k
                juego: celda.modelData; central: celda.central
                scale: celda.central ? 1.025 : 1; opacity: celda.central ? 1 : 0.6
                Behavior on scale { NumberAnimation { duration: 140 } }
                Behavior on opacity { NumberAnimation { duration: 140 } }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    // elige al mover el ratón; solo si se movió de verdad, no cuando la cuadrícula se desplaza bajo él
                    onPositionChanged: (m) => rejilla.raton(mapToGlobal(m.x, m.y), celda.index)
                    onClicked: { rejilla.currentIndex = celda.index; v.lanzar() }
                }
            }
        }
    }
    // Barra de desplazamiento de la cuadrícula
    Item {
        visible: v.cuadricula && rejilla.contentHeight > rejilla.height
        x: rejilla.x + rejilla.width + 12 * v.k; y: rejilla.y; width: 3 * v.k; height: rejilla.height
        Rectangle { anchors.fill: parent; color: Pal.medio; opacity: 0.35 }
        Rectangle { width: parent.width; color: Rgb.neon
            y: rejilla.visibleArea.yPosition * parent.height; height: rejilla.visibleArea.heightRatio * parent.height }
    }

    // Datos del juego elegido
    Column {
        visible: v.juegos.length > 0 && !v.cuadricula
        anchors.horizontalCenter: parent.horizontalCenter; y: 716 * v.k; spacing: 8 * v.k; width: parent.width * 0.7
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: v.actual ? v.actual.nombre : ""
            color: Pal.texto; font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 34 * v.k }
        Mono { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: v.actual ? "◢ " + v.actual.origen : ""; color: Pal.medio; font.pixelSize: 12 * v.k; tracking: 3 * v.k }
    }
    // Lanzar
    Item {
        visible: v.juegos.length > 0 && !v.cuadricula
        anchors.horizontalCenter: parent.horizontalCenter; y: 806 * v.k; width: 260 * v.k; height: 62 * v.k
        Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            layer.enabled: true; layer.effect: Brillo { radio: 0.4 }
            ShapePath { strokeWidth: 0; strokeColor: "transparent"; fillColor: Rgb.neon
                PathSvg { path: "M" + 22 * v.k + " 0H" + 260 * v.k + "L" + 238 * v.k + " " + 62 * v.k + "H0Z" } } }
        Text { anchors.centerIn: parent; text: "▶  LANZAR"; color: Pal.base; font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 18 * v.k; font.letterSpacing: 3 * v.k }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: v.lanzar() }
    }
    // Juego elegido en la cuadrícula
    Row {
        visible: v.cuadricula
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 50 * v.k; spacing: 16 * v.k
        Text { id: nomA; text: v.actual ? v.actual.nombre : ""; color: Pal.texto; font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 26 * v.k
            width: Math.min(implicitWidth, v.width * 0.36); elide: Text.ElideRight }
        Mono { anchors.baseline: nomA.baseline; text: v.actual ? "◢ " + v.actual.origen : ""; color: Pal.medio; font.pixelSize: 12 * v.k; tracking: 3 * v.k }
    }
    // Sin juegos
    Column {
        visible: v.juegos.length === 0
        anchors.centerIn: parent; spacing: 18 * v.k
        Text { text: "遊"; color: Pal.medio; font.family: Pal.cjk; font.pixelSize: 120 * v.k; anchors.horizontalCenter: parent.horizontalCenter }
        Text { text: "NO HAY JUEGOS DESCARGADOS"; color: Pal.texto; font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 28 * v.k; font.letterSpacing: 4 * v.k; anchors.horizontalCenter: parent.horizontalCenter }
        Mono { text: "Cuando instales juegos en Steam aparecerán aquí."; color: Pal.texto2; font.pixelSize: 14 * v.k; tracking: 0.6 * v.k; anchors.horizontalCenter: parent.horizontalCenter }
    }
    // Abrir Steam y ayuda
    Item {
        anchors.left: parent.left; anchors.leftMargin: 48 * v.k; anchors.bottom: parent.bottom; anchors.bottomMargin: 44 * v.k; width: 190 * v.k; height: 44 * v.k
        Chaflan { anchors.fill: parent; tr: 8; bl: 8; relleno: Pal.panel; borde: abrir.containsMouse ? Rgb.neon : Pal.medio; diagonales: false }
        Mono { anchors.centerIn: parent; text: "ABRIR STEAM"; font.pixelSize: 12 * v.k; color: abrir.containsMouse ? Rgb.neon : Pal.texto2 }
        MouseArea { id: abrir; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: v.salir("STEAM") }
    }
    Mono {
        anchors.right: parent.right; anchors.rightMargin: 48 * v.k; anchors.bottom: parent.bottom; anchors.bottomMargin: 56 * v.k
        text: (v.cuadricula ? "◀ ▶ ▲ ▼" : "◀ ▶") + " ELEGIR   ·   INTRO / Ⓐ LANZAR   ·   ESC / Ⓑ SALIR"; color: Pal.apagado; font.pixelSize: 12 * v.k; tracking: 2 * v.k
    }
    Shortcut { sequence: "Esc"; onActivated: v.salir("") }
}

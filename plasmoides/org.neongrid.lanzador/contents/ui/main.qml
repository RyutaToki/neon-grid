// Menú TODAS: sustituye a Kickoff. Lo abren el bloque superior del dock y la tecla Meta.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import "comun"
import "comun/Pal.js" as Pal

PlasmoidItem {
    id: root
    Plasmoid.icon: "applications-all"
    switchWidth: 100000; switchHeight: 100000
    preferredRepresentation: compactRepresentation

    property var apps: []
    property string categoria: "TODAS"
    property string consulta: ""
    readonly property var orden: ["TODAS", "INTERNET", "MULTIMEDIA", "JUEGOS", "OFICINA", "GRÁFICOS", "DESARROLLO", "UTILIDADES", "SISTEMA", "OTROS"]
    readonly property string script: Qt.resolvedUrl("../code/apps.py").toString().replace("file://", "")
    readonly property string cmdEnergia: "python3 -I -S '" + Qt.resolvedUrl("../../../org.neongrid.dock/contents/code/energia.py").toString().replace("file://", "") + "'"
    readonly property string cmdLista: "python3 -I -S '" + script + "'"

    function plano(t) { return t.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "") }
    readonly property var filtradas: {
        var q = plano(consulta.trim()), r = []
        for (var i = 0; i < apps.length; i++) {
            var a = apps[i]
            if (q !== "") { if (a.busca.indexOf(q) >= 0) r.push(a) }
            else if (categoria === "TODAS" || a.cat === categoria) r.push(a)
        }
        return r
    }
    function cuenta(c) {
        if (c === "TODAS") return apps.length
        var n = 0
        for (var i = 0; i < apps.length; i++) if (apps[i].cat === c) n++
        return n
    }
    function lanzar(a) { if (a) { ex.connectSource("kstart --application '" + a.id + "'"); root.expanded = false } }
    function orden2(c) { ex.connectSource(c); root.expanded = false }

    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => {
            if (src === root.cmdLista) { try { root.apps = JSON.parse(data["stdout"] || "[]") } catch (e) {} }
            disconnectSource(src)
        }
    }
    Component.onCompleted: ex.connectSource(cmdLista)
    onExpandedChanged: {
        if (root.expanded) { consulta = ""; categoria = "TODAS"; ex.connectSource(cmdLista) }
    }

    // En el panel no se ve nada: el bloque visible lo dibuja el dock.
    // En un panel horizontal (dock abajo) ocupa 1x1 para no robar sitio a los accesos.
    compactRepresentation: Item {
        readonly property bool hz: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
        Layout.minimumHeight: 1; Layout.preferredHeight: 1; Layout.maximumHeight: 1
        Layout.minimumWidth: 1; Layout.preferredWidth: 1; Layout.maximumWidth: hz ? 1 : -1; Layout.fillWidth: !hz
    }

    fullRepresentation: Item {
        id: caja
        Layout.minimumWidth: 780; Layout.preferredWidth: 780; Layout.maximumWidth: 780
        Layout.minimumHeight: 560; Layout.preferredHeight: 560; Layout.maximumHeight: 560
        focus: true
        Connections {
            target: root
            function onExpandedChanged() { if (root.expanded) { busca.text = ""; rejilla.currentIndex = 0; Qt.callLater(busca.forceActiveFocus) } }
        }

        // Cabecera
        Text { id: tit; x: 8; y: 6; text: "TODAS"; color: Pal.texto; font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 20; font.letterSpacing: 4 }
        Text { anchors.left: tit.right; anchors.leftMargin: 10; anchors.baseline: tit.baseline; text: "全機能"; color: Pal.medio; font.family: Pal.cjk; font.pixelSize: 12 }
        Mono { x: 8; y: 33; text: "// " + root.filtradas.length + (root.filtradas.length === 1 ? " PROGRAMA" : " PROGRAMAS"); color: Rgb.neon; font.pixelSize: 10; tracking: 2 }

        // Buscador
        Item {
            x: 200; y: 6; width: 572; height: 40
            Chaflan { anchors.fill: parent; tr: 10; bl: 10; relleno: Pal.base; borde: busca.activeFocus ? Rgb.neon : Pal.medio; diagonales: busca.activeFocus }
            Linea { x: 12; y: 11; lado: 18; color: busca.activeFocus ? Rgb.neon : Pal.medio; d: "M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14zM21 21l-5-5" }
            TextInput {
                id: busca
                x: 40; width: parent.width - 52; height: parent.height; verticalAlignment: TextInput.AlignVCenter
                color: Pal.texto; selectionColor: Rgb.neon; selectedTextColor: Pal.base; font.family: Pal.mono; font.pixelSize: 14
                onTextChanged: { root.consulta = text; rejilla.currentIndex = 0 }
                Keys.onDownPressed: rejilla.currentIndex = Math.min(rejilla.count - 1, rejilla.currentIndex + rejilla.columnas)
                Keys.onUpPressed: rejilla.currentIndex = Math.max(0, rejilla.currentIndex - rejilla.columnas)
                Keys.onLeftPressed: (e) => { if (text === "") rejilla.currentIndex = Math.max(0, rejilla.currentIndex - 1); else e.accepted = false }
                Keys.onRightPressed: (e) => { if (text === "") rejilla.currentIndex = Math.min(rejilla.count - 1, rejilla.currentIndex + 1); else e.accepted = false }
                Keys.onReturnPressed: root.lanzar(root.filtradas[rejilla.currentIndex])
                Keys.onEnterPressed: root.lanzar(root.filtradas[rejilla.currentIndex])
                Keys.onEscapePressed: root.expanded = false
                Text { anchors.verticalCenter: parent.verticalCenter; visible: !busca.text; text: "BUSCAR PROGRAMA…"; color: Pal.anclado; font.family: Pal.mono; font.pixelSize: 12; font.letterSpacing: 2 }
            }
        }

        Rectangle { x: 0; y: 54; width: 780; height: 1; color: Pal.linea }

        // Categorías
        Column {
            x: 0; y: 62; width: 184; spacing: 2
            Repeater {
                model: root.orden
                Item {
                    readonly property int n: root.cuenta(modelData)
                    readonly property bool sel: root.consulta === "" && root.categoria === modelData
                    visible: n > 0
                    width: 184; height: visible ? 34 : 0
                    Chaflan { anchors.fill: parent; tr: 8; bl: 8; relleno: parent.sel ? Rgb.oscuro : (zonaCat.containsMouse ? Pal.panel : "transparent")
                        borde: parent.sel ? Rgb.neon : "transparent" }
                    Rectangle { visible: parent.sel; x: 1; y: 9; width: 3; height: 16; color: Rgb.neon }
                    Mono { x: 14; anchors.verticalCenter: parent.verticalCenter; text: modelData; font.pixelSize: 11; tracking: 1.6; color: parent.sel ? Rgb.neon : Pal.texto2 }
                    Mono { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: parent.n; font.pixelSize: 10; tracking: 0; color: Pal.medio }
                    MouseArea { id: zonaCat; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { busca.text = ""; root.categoria = modelData; rejilla.currentIndex = 0; busca.forceActiveFocus() } }
                }
            }
        }
        Rectangle { x: 192; y: 54; width: 1; height: 458; color: Pal.linea }

        // Programas
        GridView {
            id: rejilla
            x: 200; y: 62; width: 580; height: 442; clip: true
            readonly property int columnas: 5
            cellWidth: 114; cellHeight: 104
            model: root.filtradas
            boundsBehavior: Flickable.StopAtBounds
            highlightFollowsCurrentItem: false
            delegate: Item {
                id: ficha
                required property var modelData
                required property int index
                width: 110; height: 100
                readonly property bool marcada: GridView.isCurrentItem
                Chaflan { anchors.fill: parent; tr: 10; bl: 10
                    relleno: zonaApp.containsMouse || ficha.marcada ? Rgb.oscuro : "transparent"
                    borde: zonaApp.containsMouse || ficha.marcada ? Rgb.neon : "transparent" }
                Kirigami.Icon { x: 35; y: 12; width: 40; height: 40; source: ficha.modelData.icono; fallback: "application-x-executable" }
                Text { x: 6; y: 58; width: 98; height: 34; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                    text: ficha.modelData.nombre; color: zonaApp.containsMouse || ficha.marcada ? Pal.texto : Pal.texto2; font.family: Pal.titulo; font.pixelSize: 12 }
                MouseArea { id: zonaApp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.lanzar(ficha.modelData) }
            }
            Mono { anchors.centerIn: parent; visible: rejilla.count === 0; text: "[ SIN RESULTADOS ]"; color: Pal.anclado; font.pixelSize: 12 }
        }

        Rectangle { x: 0; y: 512; width: 780; height: 1; color: Pal.linea }

        // Sesión
        Row {
            x: 0; y: 520; spacing: 8
            Accion { texto: "BLOQUEAR"; d: "M6 11h12v10H6zM8.500 11V7a3.500 3.500 0 0 1 7 0v4"; onPulsado: root.orden2("loginctl lock-session") }
            Accion { texto: "SUSPENDER"; d: "M20 14A8 8 0 1 1 10 4a6.500 6.500 0 0 0 10 10z"; onPulsado: root.orden2("systemctl suspend") }
            Accion { texto: "CERRAR SESIÓN"; d: "M10 4H5v16h5M15 8l4 4-4 4M19 12H9"; onPulsado: root.orden2("qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptLogout") }
            Accion { texto: "REINICIAR"; d: "M20 12a8 8 0 1 1-2.400-5.700M20 3v5h-5"; onPulsado: root.orden2(root.cmdEnergia) }
            Accion { texto: "APAGAR"; d: "M12 2v10M18.400 6.600a9 9 0 1 1-12.800 0"; onPulsado: root.orden2(root.cmdEnergia) }
        }
    }

    component Accion: Item {
        id: ac; property string texto; property string d; signal pulsado()
        width: 150; height: 34
        Chaflan { anchors.fill: parent; tr: 8; bl: 8; relleno: zona.containsMouse ? Rgb.oscuro : Pal.panel; borde: zona.containsMouse ? Rgb.neon : Pal.linea; diagonales: zona.containsMouse }
        Row {
            anchors.centerIn: parent; spacing: 6
            Linea { anchors.verticalCenter: parent.verticalCenter; lado: 14; d: ac.d; color: zona.containsMouse ? Rgb.neon : Pal.medio }
            Mono { anchors.verticalCenter: parent.verticalCenter; text: ac.texto; font.pixelSize: 10; tracking: 1; color: zona.containsMouse ? Rgb.neon : Pal.texto2 }
        }
        MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ac.pulsado() }
    }
}

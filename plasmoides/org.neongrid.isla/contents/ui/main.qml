// Isla dinámica del panel superior: Claude Code integrado en ESTACIÓN.
// La píldora vive en el centro de la barra y cambia de forma según lo que hace Claude; al pulsarla
// (o con Meta+C) se despliega el chat. Habla con el servicio neongrid-isla por HTTP en 127.0.0.1.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import "comun"
import "comun/Pal.js" as Pal

PlasmoidItem {
    id: root
    switchWidth: 100000; switchHeight: 100000
    preferredRepresentation: compactRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.icon: "dialog-messages"
    toolTipMainText: ""; toolTipSubText: ""
    hideOnWindowDeactivate: true

    readonly property string base: "http://127.0.0.1:47821"
    property string token: ""
    property int version: 0
    property bool conectado: false
    property string fase: "reposo"      // reposo | pensando | escribiendo | herramienta | permiso
    property string detalle: ""
    property string ultimo: ""
    property string sesion: ""
    property real coste: 0
    property string aviso: ""           // actividad en vivo: comienzo de la respuesta, con el chat cerrado
    property bool sinLeer: false
    property bool cargando: false
    property var indices: ({})
    readonly property bool trabajando: fase !== "reposo"
    readonly property color alerta: Pal.alerta

    ListModel { id: mensajes }

    // ---------- comunicación con neongrid-isla ----------
    readonly property string cmdToken: "cat \"$HOME/.local/state/neongrid-isla/token\""
    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => {
            if (src === root.cmdToken) {
                var t = String(data.stdout || "").trim()
                if (t !== "" && t !== root.token) { root.token = t; root.version = 0 }
                if (t !== "") root.sondear()
                else reintento.start()
            }
            disconnectSource(src)
        }
    }
    // Conversaciones guardadas (botón VENTANAS): NUEVA guarda la actual y aquí se vuelve a cualquiera.
    property bool verVentanas: false
    property string cid: ""
    property string titulo: ""
    ListModel { id: conversaciones }
    function cargarVentanas() {
        api("/conversaciones", undefined, function (r) {
            if (!r) return
            conversaciones.clear()
            for (var i = 0; i < r.conversaciones.length; i++) {
                var c = r.conversaciones[i]
                conversaciones.append({ cid: c.id, titulo: c.titulo, fecha: c.fecha, n: c.n, activa: c.activa })
            }
        })
    }
    function abrirConversacion(id) { verVentanas = false; api("/abrir", { id: id }) }
    function nuevaConversacion() { verVentanas = false; api("/nueva", {}) }
    onVerVentanasChanged: if (verVentanas) cargarVentanas()
    function leerToken() { ex.connectSource(cmdToken) }
    Component.onCompleted: leerToken()

    function api(ruta, cuerpo, cb) {
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            var r = null
            if (x.status === 200) { try { r = JSON.parse(x.responseText) } catch (e) {} }
            if (cb) cb(r, x.status)
        }
        x.open(cuerpo === undefined ? "GET" : "POST", base + ruta)
        x.setRequestHeader("X-Isla-Token", token)
        if (cuerpo === undefined) x.send()
        else { x.setRequestHeader("Content-Type", "application/json"); x.send(JSON.stringify(cuerpo)) }
    }
    property int sondeo: 0
    function sondear() {
        var yo = ++sondeo
        api("/eventos?desde=" + version, undefined, function (r, st) {
            if (yo !== sondeo) return
            if (!r) { conectado = false; reintento.start(); return }
            conectado = true
            aplicar(r)
            sondear()
        })
    }
    // Si el servicio se reinicia cambia el token: se vuelve a leer antes de reintentar.
    Timer { id: reintento; interval: 2000; onTriggered: root.leerToken() }

    function anadir(m) {
        indices[m.id] = mensajes.count
        mensajes.append({ mid: m.id, tipo: m.tipo, texto: m.texto || "", detalle: m.detalle || "", estado: m.estado || "",
                          nombre: m.nombre || "", rid: m.rid || "", extra: m.extra || "" })
    }
    function aplicar(r) {
        if (r.reset) {
            cargando = true
            mensajes.clear(); indices = {}
            for (var i = 0; i < r.mensajes.length; i++) anadir(r.mensajes[i])
            ponerEstado(r.estado, false)
            cargando = false
        } else {
            for (var j = 0; j < r.ops.length; j++) {
                var op = r.ops[j]
                if (op.op === "nuevo") anadir(op.m)
                else if (op.op === "act") {
                    var k = indices[op.id]
                    if (k !== undefined) for (var c in op.c) mensajes.setProperty(k, c, op.c[c])
                } else if (op.op === "estado") ponerEstado(op.e, true)
                else if (op.op === "limpiar") { mensajes.clear(); indices = {} }
            }
        }
        version = r.v
    }
    function ponerEstado(e, enVivo) {
        fase = e.fase; detalle = e.detalle || ""; ultimo = e.ultimo || ""; sesion = e.sesion || ""; cid = e.cid || ""; titulo = e.titulo || ""; coste = e.coste || 0
        if (enVivo && e.terminado && !root.expanded) {
            aviso = ultimo || "Listo"
            sinLeer = true
            finAviso.restart()
        }
    }
    Timer { id: finAviso; interval: 7000; onTriggered: root.aviso = "" }
    onExpandedChanged: if (expanded) { sinLeer = false; aviso = "" }

    function enviar(t) {
        t = t.trim()
        if (t === "") return
        if (t === "/nueva" || t === "/clear") { nuevaConversacion(); return }
        verVentanas = false
        api("/enviar", { texto: t })
    }
    function permiso(rid, decision, respuestas) { api("/permiso", { rid: rid, decision: decision, respuestas: respuestas }) }

    readonly property string etiquetaFase: {
        if (!conectado) return "SIN CONEXIÓN"
        if (fase === "pensando") return "PENSANDO"
        if (fase === "escribiendo") return "ESCRIBIENDO"
        if (fase === "permiso") return "PERMISO · " + detalle.toUpperCase()
        if (fase === "herramienta") { var p = detalle.split(" · "); return p[0].toUpperCase() }
        return "CLAUDE"
    }
    readonly property string subFase: fase === "herramienta" ? detalle.split(" · ").slice(1).join(" · ") : ""

    // ================= PÍLDORA (en el panel) =================
    compactRepresentation: Item {
        id: hueco
        Layout.minimumWidth: 470; Layout.preferredWidth: 470; Layout.maximumWidth: 470
        Layout.fillHeight: true

        readonly property string modo: root.fase === "permiso" ? "permiso"
                                      : root.trabajando ? "activo"
                                      : root.aviso !== "" ? "aviso" : "reposo"
        readonly property color tinta: modo === "permiso" ? root.alerta : Rgb.neon

        // Plasma pinta detrás del applet abierto un resalte (widgets/tabbar) con el acento rojo fijo:
        // se anula y en su lugar la píldora lleva su halo RGB mientras el chat está abierto.
        function quitarResalte() {
            var p = hueco.parent
            for (var n = 0; p && n < 4; n++, p = p.parent) {
                for (var i = 0; i < p.children.length; i++) {
                    var c = p.children[i]
                    if (c !== hueco && c.imagePath !== undefined && String(c.imagePath).indexOf("widgets/tabbar") >= 0) {
                        c.opacity = 0; c.visible = false
                    }
                }
            }
        }
        Component.onCompleted: Qt.callLater(quitarResalte)
        onParentChanged: Qt.callLater(quitarResalte)
        Connections { target: root; function onExpandedChanged() { hueco.quitarResalte() } }

        Item {
            id: pildora
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -1
            height: hueco.modo === "reposo" ? 30 : 34
            width: hueco.modo === "reposo" ? (zona.containsMouse ? 196 : 178)
                 : hueco.modo === "aviso" ? 464
                 : hueco.modo === "permiso" ? 400 : 372
            scale: zona.pressed ? 0.95 : 1
            // Rebote tipo isla: muelle con poca amortiguación al cambiar de forma.
            Behavior on width { SpringAnimation { spring: 3.2; damping: 0.26; epsilon: 0.3 } }
            Behavior on height { SpringAnimation { spring: 4; damping: 0.3; epsilon: 0.2 } }
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

            // Halo exterior cuando trabaja o pide permiso.
            Rectangle {
                anchors.fill: parent; anchors.margins: -3
                radius: height / 2; color: "transparent"
                border.width: 2; border.color: hueco.tinta
                opacity: root.expanded ? 0.75 : hueco.modo === "reposo" ? 0 : halo.valor
                Behavior on opacity { NumberAnimation { duration: 250 } }
                QtObject { id: halo; property real valor: 0.15 }
                SequentialAnimation {
                    running: hueco.modo !== "reposo"; loops: Animation.Infinite
                    NumberAnimation { target: halo; property: "valor"; to: hueco.modo === "permiso" ? 0.9 : 0.55; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { target: halo; property: "valor"; to: 0.12; duration: 900; easing.type: Easing.InOutSine }
                }
            }
            Rectangle {
                id: cuerpo
                anchors.fill: parent
                radius: height / 2
                color: "#000000"
                border.width: 1
                border.color: hueco.modo === "reposo" ? (zona.containsMouse ? Pal.medio : Pal.linea) : hueco.tinta
                clip: true
                Behavior on border.color { ColorAnimation { duration: 200 } }

                // Barrido de luz mientras trabaja.
                Rectangle {
                    visible: hueco.modo === "activo"
                    width: 90; height: 2; y: parent.height - 3; radius: 1
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 0.5; color: Rgb.neon }
                        GradientStop { position: 1; color: "transparent" } }
                    NumberAnimation on x { running: hueco.modo === "activo"; loops: Animation.Infinite
                        from: -90; to: pildora.width; duration: 1400; easing.type: Easing.InOutQuad }
                }

                Chispa {
                    id: chispaPildora
                    x: 9; anchors.verticalCenter: parent.verticalCenter
                    lado: 18; color: hueco.tinta
                    girando: root.trabajando
                }
                Item {
                    id: centro
                    anchors { left: chispaPildora.right; leftMargin: 9; right: ladoDer.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    height: parent.height
                    // Cada estado tiene su texto; al cambiar se funden.
                    Text {
                        id: tReposo
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: hueco.modo === "reposo" ? 1 : 0; visible: opacity > 0
                        text: root.conectado ? "CLAUDE" : "SIN CONEXIÓN"
                        color: root.conectado ? Pal.texto : Pal.apagado
                        font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 12; font.letterSpacing: 3
                        Behavior on opacity { NumberAnimation { duration: 180 } }
                    }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; spacing: 8; clip: true
                        opacity: hueco.modo === "activo" || hueco.modo === "permiso" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 220 } }
                        Text {
                            id: tFase
                            text: root.etiquetaFase; color: hueco.tinta
                            font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 12; font.letterSpacing: 2
                        }
                        Text {
                            width: parent.width - tFase.width - 8
                            text: root.subFase; elide: Text.ElideRight; color: Pal.texto2
                            font.family: Pal.mono; font.pixelSize: 11
                            anchors.verticalCenter: tFase.verticalCenter
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        opacity: hueco.modo === "aviso" ? 1 : 0; visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 260 } }
                        text: root.aviso; elide: Text.ElideRight; color: Pal.texto
                        font.family: Pal.titulo; font.pixelSize: 12
                    }
                }
                // Lado derecho: ecualizador al trabajar, punto si hay respuesta sin leer.
                Item {
                    id: ladoDer
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    width: hueco.modo === "reposo" ? 8 : 22; height: 14
                    Ecualizador { anchors.fill: parent; visible: hueco.modo === "activo"; color: Rgb.neon }
                    Rectangle {
                        visible: hueco.modo === "reposo" || hueco.modo === "aviso" || hueco.modo === "permiso"
                        anchors.centerIn: parent; width: 7; height: 7; radius: 3.5
                        color: hueco.modo === "permiso" ? root.alerta : Rgb.neon
                        opacity: (root.sinLeer || hueco.modo !== "reposo") ? 1 : (root.conectado ? 0.25 : 0)
                        SequentialAnimation on scale {
                            running: root.sinLeer || hueco.modo === "permiso"; loops: Animation.Infinite
                            NumberAnimation { to: 1.5; duration: 500; easing.type: Easing.OutQuad }
                            NumberAnimation { to: 1; duration: 500; easing.type: Easing.InQuad }
                        }
                    }
                }
            }
            MouseArea {
                id: zona; anchors.fill: parent; anchors.margins: -4
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                onClicked: (m) => {
                    if (m.button === Qt.MiddleButton) { if (root.trabajando) root.api("/parar", {}); return }
                    root.expanded = !root.expanded
                }
            }
        }
    }

    // ================= CHAT DESPLEGADO =================
    fullRepresentation: Item {
        id: chat
        Layout.preferredWidth: 760; Layout.preferredHeight: 660
        Layout.minimumWidth: 560; Layout.minimumHeight: 420

        // Entrada animada: cae desde la isla con un pequeño rebote.
        Item {
            id: contenido
            anchors.fill: parent
            transformOrigin: Item.Top
            ParallelAnimation {
                id: entrada
                NumberAnimation { target: contenido; property: "opacity"; from: 0; to: 1; duration: 220 }
                NumberAnimation { target: contenido; property: "scale"; from: 0.9; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                NumberAnimation { target: desliz; property: "y"; from: -24; to: 0; duration: 420; easing.type: Easing.OutBack }
            }
            transform: Translate { id: desliz }
            Connections {
                target: root
                function onExpandedChanged() {
                    if (root.expanded) { entrada.restart(); campo.forceActiveFocus(); Qt.callLater(lista.alFinal) }
                }
            }

            // ---- cabecera ----
            Item {
                id: cabecera
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: 52
                Chispa { id: chCab; x: 6; anchors.verticalCenter: parent.verticalCenter; lado: 26; color: Rgb.neon; girando: root.trabajando }
                Column {
                    anchors { left: chCab.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Text { text: "CLAUDE CODE"; color: Pal.texto
                        font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 15; font.letterSpacing: 3 }
                    Mono {
                        text: (root.conectado ? (root.trabajando ? "● " + root.etiquetaFase : "○ EN ESPERA") : "× SERVICIO PARADO")
                              + "  ·  " + (root.titulo !== "" ? root.titulo : "conversación nueva") + (root.coste > 0 ? "  ·  $" + root.coste.toFixed(2) : "")
                        color: root.fase === "permiso" ? root.alerta : (root.trabajando ? Rgb.neon : Pal.apagado)
                        font.pixelSize: 10; tracking: 1.4
                        width: cabecera.width - 420; elide: Text.ElideRight
                    }
                }
                Row {
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Boton { texto: "PARAR"; icono: "M6 6h12v12H6z"; visible: root.trabajando; acento: true
                        onPulsado: root.api("/parar", {}) }
                    Boton { texto: "TERMINAL"; icono: "M4 17l6-5-6-5M12 19h8"; onPulsado: { root.api("/terminal", {}); root.expanded = false } }
                    Boton { texto: "NUEVA"; icono: "M12 5v14M5 12h14"; onPulsado: root.nuevaConversacion() }
                    Boton {
                        texto: "VENTANAS"; marcado: root.verVentanas
                        icono: "M3 5h13v10H3zM8 19h13V9"
                        onPulsado: root.verVentanas = !root.verVentanas
                    }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Pal.linea }
            }

            // ---- mensajes ----
            ListView {
                id: lista
                anchors { left: parent.left; right: parent.right; top: cabecera.bottom; bottom: pie.top; topMargin: 4; bottomMargin: 6 }
                clip: true
                spacing: 10
                model: mensajes
                boundsBehavior: Flickable.StopAtBounds
                QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                property bool pegado: true
                function alFinal() { positionViewAtEnd(); pegado = true }
                onMovementEnded: pegado = atYEnd
                onCountChanged: if (pegado) Qt.callLater(alFinal)
                onContentHeightChanged: if (pegado) Qt.callLater(alFinal)
                header: Item { width: 1; height: 8 }
                footer: Item {
                    width: lista.width; height: root.trabajando && root.fase !== "permiso" ? 34 : 8
                    Behavior on height { NumberAnimation { duration: 200 } }
                    Row {
                        x: 14; anchors.verticalCenter: parent.verticalCenter; spacing: 10
                        visible: root.trabajando && root.fase !== "permiso"
                        Puntos { anchors.verticalCenter: parent.verticalCenter }
                        Mono { text: root.etiquetaFase + (root.subFase ? " · " + root.subFase : ""); color: Pal.apagado
                            font.pixelSize: 10; width: lista.width - 90; elide: Text.ElideRight }
                    }
                }
                add: Transition {
                    enabled: !root.cargando
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260 }
                        NumberAnimation { property: "x"; from: 18; to: 0; duration: 340; easing.type: Easing.OutCubic }
                    }
                }
                delegate: Loader {
                    width: ListView.view.width - 14
                    required property var model
                    required property int index
                    property var m: model
                    sourceComponent: model.tipo === "usuario" ? cUsuario
                                   : model.tipo === "claude" ? cClaude
                                   : model.tipo === "herramienta" ? cHerramienta
                                   : model.tipo === "permiso" ? cPermiso : cAviso
                }

                // Vacío: invitación con sugerencias.
                Column {
                    anchors.centerIn: parent
                    visible: mensajes.count === 0
                    spacing: 16
                    Chispa { anchors.horizontalCenter: parent.horizontalCenter; lado: 54; color: Rgb.neon; girando: false; respira: true }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "¿EN QUÉ TE AYUDO?"; color: Pal.texto
                        font.family: Pal.titulo; font.weight: Font.Black; font.pixelSize: 18; font.letterSpacing: 4 }
                    Mono { anchors.horizontalCenter: parent.horizontalCenter; text: "CLAUDE CODE · ~/claude · MODO AUTO"; color: Pal.apagado; font.pixelSize: 10 }
                    Flow {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(lista.width - 40, 560); spacing: 8
                        Repeater {
                            model: ["¿Cómo va el sistema?", "Busca actualizaciones", "¿Qué ocupa más en el disco?", "Resume mis memorias"]
                            Item {
                                width: tSug.implicitWidth + 28; height: 32
                                Chaflan { anchors.fill: parent; tr: 8; bl: 8; relleno: zSug.containsMouse ? Rgb.oscuro : "transparent"
                                    borde: zSug.containsMouse ? Rgb.neon : Pal.linea }
                                Text { id: tSug; anchors.centerIn: parent; text: modelData; color: Pal.texto2; font.family: Pal.titulo; font.pixelSize: 12 }
                                MouseArea { id: zSug; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.enviar(modelData) }
                            }
                        }
                    }
                }
            }

            // ---- conversaciones (VENTANAS) ----
            Rectangle {
                id: panelVentanas
                anchors { left: parent.left; right: parent.right; top: cabecera.bottom; bottom: pie.top; bottomMargin: 6 }
                visible: root.verVentanas
                color: "#030303"
                z: 5
                MouseArea { anchors.fill: parent }   // que no pase el clic a los mensajes
                Mono {
                    id: tituloVentanas
                    x: 14; y: 12
                    text: "CONVERSACIONES  ·  " + conversaciones.count + (root.trabajando ? "  ·  CAMBIAR CORTA LA RESPUESTA EN CURSO" : "")
                    color: root.trabajando ? root.alerta : Pal.apagado; font.pixelSize: 10; tracking: 1.4
                }
                ListView {
                    anchors { left: parent.left; right: parent.right; top: tituloVentanas.bottom; bottom: parent.bottom; topMargin: 10; leftMargin: 8; rightMargin: 8 }
                    clip: true; spacing: 6
                    model: conversaciones
                    boundsBehavior: Flickable.StopAtBounds
                    QQC.ScrollBar.vertical: QQC.ScrollBar { policy: QQC.ScrollBar.AsNeeded }
                    delegate: Item {
                        id: fila
                        required property string cid
                        required property string titulo
                        required property real fecha
                        required property int n
                        required property bool activa
                        width: ListView.view.width - 10; height: 46
                        Chaflan { anchors.fill: parent; tr: 8; bl: 8
                            relleno: fila.activa ? Rgb.oscuro : (zFila.containsMouse ? "#0c0c0c" : "transparent")
                            borde: fila.activa || zFila.containsMouse ? Rgb.neon : Pal.linea }
                        MouseArea { id: zFila; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: fila.activa ? (root.verVentanas = false) : root.abrirConversacion(fila.cid) }
                        Column {
                            anchors { left: parent.left; leftMargin: 14; right: borrar.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            spacing: 3
                            Text { width: parent.width; elide: Text.ElideRight; text: fila.titulo
                                color: fila.activa ? Rgb.neon : Pal.texto; font.family: Pal.titulo; font.pixelSize: 13; font.weight: Font.Bold }
                            Mono { text: (fila.activa ? "ACTUAL  ·  " : "") + Qt.formatDateTime(new Date(fila.fecha * 1000), "dd/MM HH:mm")
                                         + "  ·  " + fila.n + (fila.n === 1 ? " mensaje" : " mensajes")
                                   color: Pal.apagado; font.pixelSize: 9 }
                        }
                        Item {
                            id: borrar
                            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            width: 26; height: 26
                            visible: !fila.activa && zFila.containsMouse || zBorrar.containsMouse
                            Linea { anchors.centerIn: parent; lado: 12; trazo: 2; d: "M6 6l12 12M18 6L6 18"
                                color: zBorrar.containsMouse ? root.alerta : Pal.apagado }
                            MouseArea { id: zBorrar; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                enabled: !fila.activa
                                onClicked: root.api("/borrar", { id: fila.cid }, function (r) { if (r) root.cargarVentanas() }) }
                        }
                    }
                }
            }

            // ---- entrada ----
            Item {
                id: pie
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: Math.min(Math.max(campo.implicitHeight + 16, 50), 160)
                Behavior on height { NumberAnimation { duration: 120 } }
                Chaflan {
                    anchors.fill: parent; tl: 0; tr: 12; bl: 12; br: 0
                    relleno: "#050505"
                    borde: campo.activeFocus ? Rgb.neon : Pal.linea
                    grosor: campo.activeFocus ? 1.5 : 1
                }
                QQC.ScrollView {
                    anchors { left: parent.left; right: enviarBtn.left; top: parent.top; bottom: parent.bottom; leftMargin: 12; rightMargin: 6; topMargin: 4; bottomMargin: 4 }
                    QQC.TextArea {
                        id: campo
                        background: null
                        wrapMode: TextEdit.Wrap
                        color: Pal.texto
                        selectionColor: Rgb.oscuro; selectedTextColor: Pal.texto
                        placeholderText: root.conectado ? "Pregúntale a Claude…  (Intro envía · Mayús+Intro, nueva línea · /nueva)" : "El servicio neongrid-isla no responde"
                        placeholderTextColor: Pal.anclado
                        font.family: Pal.titulo; font.pixelSize: 14
                        Keys.onPressed: (e) => {
                            if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !(e.modifiers & Qt.ShiftModifier)) {
                                e.accepted = true
                                if (campo.text.trim() !== "") { root.enviar(campo.text); campo.text = ""; lista.alFinal() }
                            } else if (e.key === Qt.Key_Escape) {
                                e.accepted = true
                                if (root.verVentanas) root.verVentanas = false
                                else root.expanded = false
                            }
                        }
                    }
                }
                Item {
                    id: enviarBtn
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    width: 38; height: 34
                    readonly property bool parar: root.trabajando && campo.text.trim() === ""
                    Chaflan { anchors.fill: parent; tr: 8; bl: 8
                        relleno: zEnv.containsMouse || enviarBtn.parar ? Rgb.neon : Rgb.oscuro; borde: Rgb.neon }
                    Linea { anchors.centerIn: parent; lado: 18; trazo: 2.2
                        d: enviarBtn.parar ? "M7 7h10v10H7z" : "M5 12h14M13 6l6 6-6 6"
                        color: zEnv.containsMouse || enviarBtn.parar ? Pal.base : Rgb.neon }
                    MouseArea { id: zEnv; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (enviarBtn.parar) { root.api("/parar", {}); return }
                            root.enviar(campo.text); campo.text = ""; campo.forceActiveFocus(); lista.alFinal()
                        }
                    }
                }
            }
        }

        // ---------- tipos de mensaje ----------
        Component {
            id: cUsuario
            Item {
                id: us
                property var m: parent ? parent.m : null
                height: burb.height
                Item {
                    id: burb
                    anchors.right: parent.right
                    width: Math.min(tU.implicitWidth + 28, parent.width * 0.8)
                    height: tU.height + 18
                    Chaflan { anchors.fill: parent; tl: 10; br: 10; relleno: Rgb.oscuro; borde: Rgb.neon }
                    TextEdit {
                        id: tU
                        x: 14; y: 9; width: burb.width - 28
                        text: us.m ? us.m.texto : ""
                        readOnly: true; selectByMouse: true; wrapMode: Text.Wrap
                        color: Pal.texto; font.family: Pal.titulo; font.pixelSize: 14
                    }
                }
            }
        }
        Component {
            id: cClaude
            Item {
                id: cl
                property var m: parent ? parent.m : null
                height: tC.height + 6
                Rectangle { x: 2; y: 4; width: 2; height: parent.height - 6; color: Rgb.neon; opacity: 0.7 }
                TextEdit {
                    id: tC
                    x: 14; width: parent.width - 18
                    text: cl.m ? cl.m.texto + (cl.m.estado === "en curso" ? " ▍" : "") : ""
                    textFormat: TextEdit.MarkdownText
                    readOnly: true; selectByMouse: true; wrapMode: Text.Wrap
                    color: Pal.texto; selectionColor: Rgb.oscuro
                    font.family: Pal.titulo; font.pixelSize: 14
                    onLinkActivated: (l) => Qt.openUrlExternally(l)
                }
            }
        }
        Component {
            id: cHerramienta
            Item {
                id: he
                property var m: parent ? parent.m : null
                property bool abierta: false
                height: filaH.height + (abierta && salida.text !== "" ? salida.height + 8 : 0)
                Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                clip: true
                readonly property color tinta: !m ? Pal.apagado : m.estado === "error" ? "#FF5A5A" : m.estado === "denegado" || m.estado === "cortado" ? Pal.apagado : Rgb.neon
                Item {
                    id: filaH
                    width: parent.width; height: 34
                    Chaflan { anchors.fill: parent; tr: 7; bl: 7; relleno: zH.containsMouse ? "#111111" : "#0B0B0B"; borde: Pal.linea }
                    Item {
                        id: icH; x: 10; width: 16; height: 16; anchors.verticalCenter: parent.verticalCenter
                        // en curso: arco girando; ok: marca; error/denegado: aspa.
                        Rectangle {
                            visible: he.m && he.m.estado === "en curso"
                            anchors.fill: parent; radius: 8; color: "transparent"; border.width: 2; border.color: Pal.linea
                            Rectangle { width: 6; height: 6; radius: 3; color: Rgb.neon; x: 5; y: -2 }
                            RotationAnimation on rotation { running: he.m && he.m.estado === "en curso"; loops: Animation.Infinite; from: 0; to: 360; duration: 900 }
                        }
                        Linea { visible: he.m && he.m.estado !== "en curso"; anchors.centerIn: parent; lado: 16; trazo: 2.2; color: he.tinta
                            d: he.m && he.m.estado === "ok" ? "M5 12l5 5 9-10" : "M6 6l12 12M18 6L6 18" }
                    }
                    Mono {
                        id: nomH; anchors { left: icH.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                        text: he.m ? he.m.nombre.toUpperCase() : ""; color: he.tinta; font.pixelSize: 11; font.bold: true; tracking: 1.5
                    }
                    Text {
                        id: txH
                        anchors { left: nomH.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                        width: Math.min(implicitWidth, filaH.width * 0.45)
                        text: he.m ? he.m.texto : ""; elide: Text.ElideRight; color: Pal.texto2
                        font.family: Pal.titulo; font.pixelSize: 12
                    }
                    Mono {
                        anchors { left: txH.right; leftMargin: 10; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        text: he.m && he.m.detalle !== he.m.texto ? he.m.detalle.replace(/\n/g, " ⏎ ") : ""
                        elide: Text.ElideRight; color: Pal.anclado; font.pixelSize: 10; tracking: 0.3
                    }
                    MouseArea { id: zH; anchors.fill: parent; hoverEnabled: true
                        cursorShape: he.m && he.m.extra !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: he.abierta = !he.abierta }
                }
                TextEdit {
                    id: salida
                    y: filaH.height + 6; x: 12; width: parent.width - 24
                    visible: he.abierta
                    text: he.m ? (he.m.detalle ? "$ " + he.m.detalle + "\n" : "") + he.m.extra : ""
                    readOnly: true; selectByMouse: true; wrapMode: Text.WrapAnywhere
                    color: Pal.apagado; font.family: Pal.mono; font.pixelSize: 11
                }
            }
        }
        Component {
            id: cPermiso
            Item {
                id: pe
                property var m: parent ? parent.m : null
                readonly property bool pendiente: m && m.estado === "pendiente"
                readonly property bool pregunta: m && m.nombre === "AskUserQuestion"
                readonly property var preguntas: { try { return pregunta && m.extra ? JSON.parse(m.extra) : [] } catch (e) { return [] } }
                property var elegidas: ({})
                height: colP.height + 24
                Chaflan { anchors.fill: parent; tr: 12; bl: 12; relleno: pe.pendiente ? "#1A1206" : "#0B0B0B"
                    borde: pe.pendiente ? root.alerta : Pal.linea; grosor: pe.pendiente ? 1.5 : 1 }
                SequentialAnimation on opacity {
                    running: pe.pendiente; loops: Animation.Infinite
                    NumberAnimation { to: 0.82; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
                }
                Column {
                    id: colP
                    x: 14; y: 12; width: parent.width - 28; spacing: 8
                    Mono {
                        text: (pe.pregunta ? "PREGUNTA" : "PERMISO · " + (pe.m ? pe.m.nombre.toUpperCase() : ""))
                              + (pe.pendiente ? "" : "  —  " + (pe.m ? pe.m.estado.toUpperCase() : ""))
                        color: pe.pendiente ? root.alerta : Pal.apagado; font.pixelSize: 11; font.bold: true; tracking: 1.8
                    }
                    Text { visible: !pe.pregunta; width: parent.width; text: pe.m ? pe.m.texto : ""; wrapMode: Text.Wrap
                        color: Pal.texto; font.family: Pal.titulo; font.pixelSize: 14 }
                    Text { visible: !pe.pregunta && pe.m && pe.m.detalle !== "" && pe.m.detalle !== pe.m.texto
                        width: parent.width; text: pe.m ? pe.m.detalle : ""; wrapMode: Text.WrapAnywhere
                        color: Pal.texto2; font.family: Pal.mono; font.pixelSize: 11 }
                    // Preguntas de Claude (AskUserQuestion): una fila de opciones por pregunta.
                    Repeater {
                        model: pe.preguntas
                        Column {
                            id: colQ
                            property string q: modelData.question
                            width: colP.width; spacing: 6
                            Text { width: parent.width; text: colQ.q; wrapMode: Text.Wrap; color: Pal.texto
                                font.family: Pal.titulo; font.pixelSize: 14; font.weight: Font.DemiBold }
                            Flow {
                                width: parent.width; spacing: 6
                                Repeater {
                                    model: modelData.options || []
                                    Boton {
                                        texto: modelData.label
                                        marcado: pe.elegidas[colQ.q] === modelData.label
                                        habilitado: pe.pendiente
                                        onPulsado: { var e = Object.assign({}, pe.elegidas); e[colQ.q] = modelData.label; pe.elegidas = e }
                                    }
                                }
                            }
                        }
                    }
                    Row {
                        spacing: 8; visible: pe.pendiente
                        Boton { texto: pe.pregunta ? "RESPONDER" : "PERMITIR"; acento: true
                            habilitado: !pe.pregunta || Object.keys(pe.elegidas).length >= pe.preguntas.length
                            onPulsado: root.permiso(pe.m.rid, "permitir", pe.pregunta ? pe.elegidas : undefined) }
                        Boton { visible: !pe.pregunta; texto: "SIEMPRE"; onPulsado: root.permiso(pe.m.rid, "siempre") }
                        Boton { texto: "DENEGAR"; onPulsado: root.permiso(pe.m.rid, "denegar") }
                    }
                    Mono {
                        visible: pe.pregunta && !pe.pendiente
                        text: { var s = []; for (var k in pe.elegidas) s.push(pe.elegidas[k]); return s.join(" · ") }
                        color: Pal.texto2; font.pixelSize: 11
                    }
                }
            }
        }
        Component {
            id: cAviso
            Item {
                property var m: parent ? parent.m : null
                height: 22
                Mono { anchors.centerIn: parent; text: parent.m ? "— " + parent.m.texto + " —" : ""; color: Pal.apagado
                    font.pixelSize: 10; tracking: 1.2; width: Math.min(implicitWidth, parent.width); elide: Text.ElideRight }
            }
        }
    }

    // ---------- piezas ----------
    // Estrella de Claude: rayos de distinto largo; gira mientras trabaja y respira en reposo.
    component Chispa: Item {
        id: ch
        property real lado: 20
        property color color: Rgb.neon
        property bool girando: false
        property bool respira: true
        width: lado; height: lado
        Item {
            id: rayos
            anchors.fill: parent
            Repeater {
                model: 12
                Rectangle {
                    readonly property real largo: ch.lado * (index % 3 === 0 ? 0.5 : index % 3 === 1 ? 0.36 : 0.42)
                    width: Math.max(1.6, ch.lado * 0.1); height: largo; radius: width / 2
                    color: ch.color
                    x: ch.lado / 2 - width / 2; y: ch.lado / 2 - height
                    transform: Rotation { origin.x: width / 2; origin.y: height; angle: index * 30 }
                    antialiasing: true
                }
            }
            RotationAnimation on rotation {
                running: ch.girando; loops: Animation.Infinite; from: 0; to: 360; duration: 2400
            }
            SequentialAnimation on scale {
                running: ch.respira && !ch.girando; loops: Animation.Infinite
                NumberAnimation { to: 0.82; duration: 1600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 1600; easing.type: Easing.InOutSine }
            }
        }
    }
    component Ecualizador: Row {
        id: eq
        property color color: Rgb.neon
        spacing: 2
        Repeater {
            model: 5
            Rectangle {
                width: 2.6; radius: 1.3; color: eq.color
                anchors.verticalCenter: parent.verticalCenter
                height: 4
                SequentialAnimation on height {
                    loops: Animation.Infinite; running: eq.visible
                    PauseAnimation { duration: index * 90 }
                    NumberAnimation { to: 14; duration: 260 + index * 40; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 4; duration: 260 + index * 40; easing.type: Easing.InOutSine }
                }
            }
        }
    }
    component Puntos: Row {
        spacing: 5
        Repeater {
            model: 3
            Rectangle {
                width: 6; height: 6; radius: 3; color: Rgb.neon
                SequentialAnimation on opacity {
                    loops: Animation.Infinite; running: true
                    PauseAnimation { duration: index * 160 }
                    NumberAnimation { to: 0.15; duration: 320 }
                    NumberAnimation { to: 1; duration: 320 }
                    PauseAnimation { duration: (2 - index) * 160 }
                }
            }
        }
    }
    component Boton: Item {
        id: b
        property string texto: ""
        property string icono: ""
        property bool acento: false
        property bool marcado: false
        property bool habilitado: true
        signal pulsado()
        width: filaB.width + 22; height: 30
        opacity: habilitado ? 1 : 0.4
        scale: zB.pressed ? 0.94 : 1
        Behavior on scale { NumberAnimation { duration: 90 } }
        readonly property bool lleno: (acento || marcado) && habilitado ? (zB.containsMouse || marcado) : false
        Chaflan { anchors.fill: parent; tr: 7; bl: 7
            relleno: b.lleno ? Rgb.neon : (zB.containsMouse ? Rgb.oscuro : "transparent")
            borde: b.acento || b.marcado || zB.containsMouse ? Rgb.neon : Pal.linea }
        Row {
            id: filaB; anchors.centerIn: parent; spacing: 6
            Linea { visible: b.icono !== ""; d: b.icono; lado: 14; trazo: 2; anchors.verticalCenter: parent.verticalCenter
                color: b.lleno ? Pal.base : (b.acento ? Rgb.neon : Pal.texto2) }
            Text { text: b.texto; anchors.verticalCenter: parent.verticalCenter
                color: b.lleno ? Pal.base : (b.acento ? Rgb.neon : Pal.texto2)
                font.family: Pal.titulo; font.weight: Font.Bold; font.pixelSize: 11; font.letterSpacing: 1.5 }
        }
        MouseArea { id: zB; anchors.fill: parent; hoverEnabled: true; enabled: b.habilitado
            cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }
}

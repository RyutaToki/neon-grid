import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5
import org.kde.taskmanager as TM
import "comun"
import "comun/Pal.js" as Pal
import "Iconos.js" as Iconos

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.constraintHints: Plasmoid.CanFillArea
    // Abajo (horizontal) el dock mide lo que ocupan sus accesos; en un lateral llena la columna.
    readonly property bool horizontal: Plasmoid.formFactor === PlasmaCore.Types.Horizontal
    // mitad: 0 = todos los accesos; 1 = TODAS y la primera mitad; 2 = la segunda mitad y APAGAR.
    readonly property int mitad: Plasmoid.configuration.mitad
    readonly property bool conTodas: mitad !== 2
    readonly property bool conApagar: mitad !== 1
    readonly property real xGrid: horizontal ? (conTodas ? 108 : 16) : 16
    readonly property real anchoDock: xGrid + entradas.length * 74 - 8 + (conApagar ? 18 + 66 : 0) + 16
    Layout.fillWidth: !horizontal; Layout.fillHeight: true
    Layout.preferredWidth: horizontal ? Math.ceil(anchoDock * Pal.escalaDock) : -1
    Layout.minimumWidth: horizontal ? Math.ceil(anchoDock * Pal.escalaDock) : -1

    readonly property int corte: Math.ceil(Plasmoid.configuration.entradas.length / 2)
    readonly property int desde: mitad === 2 ? corte : 0
    readonly property var entradas: {
        var l = Plasmoid.configuration.entradas, r = []
        var hasta = mitad === 1 ? corte : l.length
        for (var i = desde; i < hasta; i++) {
            var c = l[i].split("|")
            r.push({ nombre: c[0] || "", app: (c[1] || "").replace(/\.desktop$/, ""), icono: c[2] || "estrella", accion: c[3] || "" })
        }
        return r
    }
    property var abiertas: ({})   // appId en minúsculas -> fila
    property string activa: ""
    property var ventanas: ({})   // appId en minúsculas -> ventanas abiertas
    readonly property string hub: Qt.resolvedUrl("../code/hub.py").toString().replace("file://", "")
    readonly property string energia: Qt.resolvedUrl("../code/energia.py").toString().replace("file://", "")
    property string modo: ""      // trabajo | remoto, lo guarda pantallas-moonlight
    property bool juegosArriba: false   // lo lee el script de KWin neongrid-juegos
    property bool reloj: false          // reloj flotante de la pantalla de arriba (servicio neongrid-reloj habilitado)
    property bool soloArriba: false     // pantalla de abajo (DP-2, la de la Xbox) apagada
    readonly property string soloArribaSh: Qt.resolvedUrl("../code/solo-arriba.sh").toString().replace("file://", "")

    // Los accesos sin aplicación solo se iluminan si su opción está vigente.
    function vigente(accion) { return accion === "juegos-pantalla" ? juegosArriba : accion === "reloj" ? reloj : accion === "solo-arriba" ? soloArriba : accion === modo }

    TM.TasksModel {
        id: tareas
        groupMode: TM.TasksModel.GroupDisabled
        filterHidden: false
        onCountChanged: root.releer()
        onDataChanged: root.releer()
        onModelReset: root.releer()
    }
    function releer() { retardo.restart() }
    Timer {
        id: retardo; interval: 60
        onTriggered: {
            var m = {}, act = "", vs = {}
            for (var i = 0; i < tareas.count; i++) {
                var idx = tareas.makeModelIndex(i)
                var app = String(tareas.data(idx, TM.AbstractTasksModel.AppId) || "").toLowerCase().replace(/\.desktop$/, "")
                if (!(app in m)) m[app] = i
                if (!(app in vs)) vs[app] = []
                var ids = tareas.data(idx, TM.AbstractTasksModel.WinIdList)
                vs[app].push({ uuid: ids && ids.length ? String(ids[0]) : "", fila: i,
                               titulo: String(tareas.data(idx, Qt.DisplayRole) || ""),
                               minimizada: !!tareas.data(idx, TM.AbstractTasksModel.IsMinimized) })
                if (tareas.data(idx, TM.AbstractTasksModel.IsActive)) { act = app; m[app] = i }
            }
            root.abiertas = m; root.activa = act; root.ventanas = vs
        }
    }
    // Panel sin fondo ni desenfoque: en la columna del dock solo se ve el fondo de pantalla.
    function sinFondo() { if (Plasmoid.containment) Plasmoid.containment.backgroundHints = PlasmaCore.Types.NoBackground }
    Component.onCompleted: { releer(); sinFondo() }

    P5.DataSource {
        id: ex; engine: "executable"
        onNewData: (src, data) => disconnectSource(src)
    }
    // Cada 2 s, en un solo proceso y sin programas externos: modo de pantallas-moonlight, clave arriba de kwinrc
    // si el servicio del reloj está habilitado y si DP-2 está apagada.
    P5.DataSource {
        engine: "executable"; interval: 2000
        connectedSources: ["sh -c 'm=; read -r m < \"$HOME/.local/state/pantallas-modo\"; g=; a=; while IFS= read -r l; do case $l in \"[\"*) g=$l;; arriba=*) [ \"$g\" = \"[Script-neongrid-juegos]\" ] && a=${l#arriba=};; esac; done < \"${XDG_CONFIG_HOME:-$HOME/.config}/kwinrc\"; r=false; [ -e \"${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/graphical-session.target.wants/neongrid-reloj.service\" ] && r=true; s=true; for f in /sys/class/drm/card*-DP-2/enabled; do v=; read -r v < \"$f\"; [ \"$v\" = enabled ] && s=false; done; echo \"$m\"; echo \"$a\"; echo \"$r\"; echo \"$s\"' 2>/dev/null"]
        onNewData: (src, data) => {
            var l = String(data.stdout || "").split("\n")
            root.modo = (l[0] || "").trim()
            root.juegosArriba = (l[1] || "").trim() === "true"
            root.reloj = (l[2] || "").trim() === "true"
            root.soloArriba = (l[3] || "").trim() === "true"
        }
    }
    function pulsar(app, accion) {
        if (accion === "hub") { ex.connectSource("python3 -I -S '" + hub + "'"); return }
        if (accion === "ventanas") {
            ex.connectSource("qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut ExposeAll")
            return
        }
        if (accion === "juegos-pantalla") {
            root.juegosArriba = !root.juegosArriba
            ex.connectSource("kwriteconfig6 --file kwinrc --group Script-neongrid-juegos --key arriba " + root.juegosArriba
                             + " && qdbus6 org.kde.KWin /KWin reconfigure")
            return
        }
        if (accion === "reloj") {   // habilitar/deshabilitar: la elección se mantiene tras reiniciar
            root.reloj = !root.reloj
            ex.connectSource("systemctl --user " + (root.reloj ? "enable" : "disable") + " --now neongrid-reloj.service")
            return
        }
        if (accion === "solo-arriba") {   // KWin guarda la configuración de pantallas, así que se mantiene tras reiniciar
            root.soloArriba = !root.soloArriba
            ex.connectSource("sh '" + soloArribaSh + "'")
            return
        }
        if (accion === "trabajo" || accion === "remoto") {
            // MODO REMOTO alterna: pulsarlo con el modo remoto puesto vuelve a trabajo (el modo por defecto)
            if (accion === "remoto" && root.modo === "remoto") accion = "trabajo"
            root.modo = accion
            ex.connectSource("\"$HOME/.local/bin/pantallas-moonlight\" --modo " + accion)
            return
        }
        var k = app.toLowerCase()
        if (k in abiertas) tareas.requestActivate(tareas.makeModelIndex(abiertas[k]))
        else ex.connectSource("kstart --application " + app)
    }

    // Se busca por identificador y no por fila: las filas se mueven al cerrarse otras ventanas.
    function cerrarVentana(uuid) {
        if (!uuid) return
        for (var i = 0; i < tareas.count; i++) {
            var idx = tareas.makeModelIndex(i)
            var ids = tareas.data(idx, TM.AbstractTasksModel.WinIdList)
            if (ids && ids.length && String(ids[0]) === uuid) { tareas.requestClose(idx); return }
        }
    }

    fullRepresentation: Item {
        Layout.fillWidth: !root.horizontal; Layout.fillHeight: true
        Layout.preferredWidth: root.horizontal ? Math.ceil(root.anchoDock * Pal.escalaDock) : -1
        Layout.minimumWidth: root.horizontal ? Math.ceil(root.anchoDock * Pal.escalaDock) : -1
        id: lienzo
        // Grosor del panel en coordenadas del diseño (antes de escalar), para centrar en horizontal.
        readonly property real grosor: lienzo.Window.height / Pal.escalaDock
        // Coordenadas absolutas dentro del panel: anula el margen que Plasma añade al applet.
        property real ox: 0; property real oy: 0
        function medir() { var p = lienzo.mapToItem(null, 0, 0); oy += p.y }
        Component.onCompleted: medir()
        Timer { interval: 1000; running: true; repeat: true; onTriggered: lienzo.medir() }
        transform: Translate { y: -lienzo.oy }
        Item {
        transformOrigin: Item.TopLeft; scale: Pal.escalaDock
        // TODAS: abre el lanzador Kickoff del propio panel.
        Item {
            visible: root.conTodas
            x: 16; y: root.horizontal ? (lienzo.grosor - 66) / 2 : 32; width: 66; height: 66
            Chaflan { anchors.fill: parent; tr: 8; bl: 8; relleno: Rgb.neon }
            Linea { anchors.centerIn: parent; lado: 34; trazo: 2.6; color: Pal.base
                d: "M12 2l9 5v10l-9 5-9-5V7zM12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8z" }
            PlasmaCore.ToolTipArea {
                anchors.fill: parent; mainText: "Todas las aplicaciones"; location: Plasmoid.location
                mainItem: Etiqueta { texto: "Todas las aplicaciones" }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: ex.connectSource("qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu") }
            }
        }
        Grid {
            x: root.xGrid; y: root.horizontal ? (lienzo.grosor - 62) / 2 : 108; spacing: 8
            flow: root.horizontal ? Grid.LeftToRight : Grid.TopToBottom
            rows: root.horizontal ? 1 : root.entradas.length
            columns: root.horizontal ? root.entradas.length : 1
            Repeater {
                model: root.entradas
                Acceso {
                    numero: root.desde + index + 1
                    nombre: modelData.accion === "juegos-pantalla"
                            ? "JUEGOS: PANTALLA DE " + (root.juegosArriba ? "ARRIBA" : "ABAJO")
                            : modelData.accion === "reloj" ? "RELOJ DE ARRIBA: " + (root.reloj ? "VISIBLE" : "OCULTO")
                            : modelData.accion === "solo-arriba" ? (root.soloArriba ? "SOLO ARRIBA: PANTALLA DE ABAJO APAGADA" : "SOLO ARRIBA: USAR SOLO LA PANTALLA DE ARRIBA") : modelData.nombre
                    trazo: Iconos.trazos[modelData.icono] || Iconos.trazos.estrella
                    abierta: modelData.app ? modelData.app.toLowerCase() in root.abiertas : root.vigente(modelData.accion)
                    activa: modelData.app ? modelData.app.toLowerCase() === root.activa : root.vigente(modelData.accion)
                    listaVentanas: root.ventanas[modelData.app.toLowerCase()] || []
                    onPulsado: root.pulsar(modelData.app, modelData.accion)
                }
            }
        }
        // APAGAR: abre el diálogo normal de Plasma, con confirmación.
        Item {
            visible: root.conApagar
            x: root.horizontal ? root.xGrid + root.entradas.length * 74 - 8 + 18 : 16
            y: root.horizontal ? (lienzo.grosor - 48) / 2 : lienzo.grosor - 70; width: 66; height: 48
            Chaflan { anchors.fill: parent; tr: 12; bl: 12; relleno: "transparent"; borde: zonaApagar.containsMouse ? Pal.medio : Pal.linea; diagonales: false }
            Linea { anchors.centerIn: parent; d: Iconos.trazos.apagar; lado: 26; trazo: 2; color: zonaApagar.containsMouse ? Rgb.neon : Pal.apagado }
            PlasmaCore.ToolTipArea {
                anchors.fill: parent; mainText: "Apagar"; location: Plasmoid.location
                mainItem: Etiqueta { texto: "Apagar" }
                MouseArea {
                    id: zonaApagar; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ex.connectSource("python3 -I -S '" + root.energia + "'")
                }
            }
        }
        }
    }

    // Texto de los tooltips del dock: en el acento RGB (el tooltip normal de Plasma usa los colores fijos del tema).
    component Etiqueta: Item {
        property string texto: ""
        implicitWidth: t.implicitWidth + 20; implicitHeight: t.implicitHeight + 12
        Text { id: t; anchors.centerIn: parent; text: parent.texto; color: Rgb.neon
            font.family: Pal.titulo; font.weight: Font.Bold; font.pixelSize: 14; font.letterSpacing: 1.5 }
        BordeTooltip {}
    }

    component Acceso: Item {
        id: a
        property int numero: 1
        property string nombre: ""
        property string trazo: ""
        property bool abierta: false
        property bool activa: false
        property var listaVentanas: []
        property bool previaAbierta: false
        signal pulsado()
        width: 66; height: 62
        readonly property color tinta: activa ? Rgb.neon : (abierta ? Pal.texto : (zona.containsMouse ? Pal.texto2 : Pal.anclado))
        Chaflan {
            anchors.fill: parent; tr: 10; bl: 10
            relleno: a.activa ? Rgb.oscuro : "transparent"
            // Borde rojo en todo lo abierto, también minimizado. El relleno marca la ventana con el foco.
            borde: (a.activa || a.abierta) ? Rgb.neon : (zona.containsMouse ? Pal.medio : Pal.linea)
            grosor: (a.activa || a.abierta) ? 2 : 1
            diagonales: a.activa || a.abierta
            layer.enabled: a.activa || a.abierta
            layer.effect: Brillo { radio: 0.4 }
        }
        Rectangle { visible: a.abierta; x: 1; width: 4; height: a.activa ? 24 : 12; y: (a.height - height) / 2; color: Rgb.neon }
        Linea { anchors.centerIn: parent; lado: 32; trazo: 2; d: a.trazo; color: a.tinta }
        property Item etiqueta: Etiqueta { texto: a.nombre }
        property Item previa: Previa {
            total: a.listaVentanas.length
            lista: a.previaAbierta ? a.listaVentanas : []
            onElegida: (fila) => { areaPrevia.hideImmediately(); tareas.requestActivate(tareas.makeModelIndex(fila)) }
            onCerrada: (uuid) => {
                if (a.listaVentanas.length <= 1) areaPrevia.hideImmediately()
                root.cerrarVentana(uuid)
            }
        }
        // Al pasar el ratón: previsualización si hay ventanas abiertas y, si no, el nombre del acceso.
        // Las imágenes solo se piden mientras está visible, para no gastar de más.
        PlasmaCore.ToolTipArea {
            id: areaPrevia
            anchors.fill: parent
            interactive: a.listaVentanas.length > 0
            location: Plasmoid.location
            mainText: a.nombre
            mainItem: a.listaVentanas.length > 0 ? a.previa : a.etiqueta
            onAboutToShow: a.previaAbierta = true
            onToolTipVisibleChanged: (mostrada) => a.previaAbierta = mostrada
            MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: a.pulsado() }
        }
    }
}

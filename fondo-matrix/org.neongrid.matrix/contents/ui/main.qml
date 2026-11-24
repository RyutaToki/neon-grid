// Fondo de pantalla: imagen fija con lluvia de números, letras y símbolos en arcoíris por detrás, dibujada en la GPU.
import QtQuick
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TM

WallpaperItem {
    id: root
    readonly property string imagen: root.configuration.Image || ""
    readonly property int celdaAncho: 14
    readonly property int celdaAlto: 22
    readonly property var juego: "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ#$%&*+=<>/\\?!@{}[]()~^|:;".split("")
    property real tick: Math.random() * 5000
    property bool tapado: false
    property real tono: (Date.now() % 20000) / 20000   // mismo ciclo que Rgb.qml de los widgets

    // Con una ventana maximizada o a pantalla completa aquí no se ve el fondo: no se gasta GPU.
    TM.VirtualDesktopInfo { id: escritorios }
    TM.ActivityInfo { id: actividades }
    TM.TasksModel {
        id: tareas
        groupMode: TM.TasksModel.GroupDisabled
        filterByScreen: true
        screenGeometry: Qt.rect(root.Screen.virtualX, root.Screen.virtualY, root.Screen.width, root.Screen.height)
        filterByVirtualDesktop: true
        virtualDesktop: escritorios.currentDesktop
        filterByActivity: true
        activity: actividades.currentActivity
        filterMinimized: true
        onCountChanged: revisar.restart()
        onDataChanged: revisar.restart()
        onModelReset: revisar.restart()
    }
    Timer {
        id: revisar; interval: 200
        onTriggered: {
            var hay = false
            for (var i = 0; i < tareas.count && !hay; i++) {
                var idx = tareas.makeModelIndex(i)
                hay = !!tareas.data(idx, TM.AbstractTasksModel.IsFullScreen)
                   || !!tareas.data(idx, TM.AbstractTasksModel.IsMaximized)
            }
            root.tapado = hay && !root.configuration.SiempreAnimar   // en la pantalla de bloqueo siempre se anima
        }
    }
    Component.onCompleted: revisar.restart()

    Timer {
        interval: 1000 / Math.max(1, root.configuration.Velocidad)
        running: !root.tapado
        repeat: true
        onTriggered: { root.tick = (root.tick + 1) % 1000000; root.tono = (Date.now() % 20000) / 20000 }
    }

    Rectangle { anchors.fill: parent; color: "#0A0A0A" }
    Image {
        id: foto
        anchors.fill: parent
        source: root.imagen
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        mipmap: true
    }
    ShaderEffectSource { id: fuenteFoto; sourceItem: foto; hideSource: true; smooth: true }

    Row {
        id: numeros
        Repeater {
            model: root.juego
            Text {
                width: root.celdaAncho; height: root.celdaAlto
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: modelData; textFormat: Text.PlainText; color: "white"
                font.family: "JetBrains Mono"; font.pixelSize: 16
            }
        }
    }
    ShaderEffectSource { id: fuenteNumeros; sourceItem: numeros; hideSource: true; smooth: false }

    ShaderEffect {
        anchors.fill: parent
        property var fondo: fuenteFoto
        property var digitos: fuenteNumeros
        property real tick: root.tick
        property real ancho: width
        property real alto: height
        property real celdaAncho: root.celdaAncho
        property real celdaAlto: root.celdaAlto
        property real intensidad: root.configuration.Intensidad / 100
        property real caracteres: root.juego.length
        property real tono: root.tono
        fragmentShader: Qt.resolvedUrl("../shaders/matrix.frag.qsb")
    }
}

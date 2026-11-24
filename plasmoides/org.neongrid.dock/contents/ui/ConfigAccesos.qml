// Configuración del dock: nombre, aplicación e icono de cada acceso, sin tocar archivos.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import "Iconos.js" as Iconos

KCM.SimpleKCM {
    id: pagina
    property var cfg_entradas: []
    property var cfg_entradasDefault: []
    property var filas: []
    Component.onCompleted: {
        var r = []
        for (var i = 0; i < cfg_entradas.length; i++) r.push(cfg_entradas[i].split("|"))
        filas = r
    }
    function guardar(i, campo, valor) {
        var f = filas.slice(); f[i] = f[i].slice(); f[i][campo] = valor; filas = f
        cfg_entradas = f.map(function (x) { return x.join("|") })
    }
    function quitar(i) {
        var f = filas.slice(); f.splice(i, 1); filas = f
        cfg_entradas = f.map(function (x) { return x.join("|") })
    }
    function anadir() {
        var f = filas.slice(); f.push(["NUEVO", "", "estrella"]); filas = f
        cfg_entradas = f.map(function (x) { return x.join("|") })
    }
    ColumnLayout {
        width: parent.width
        QQC2.Label { Layout.fillWidth: true; wrapMode: Text.Wrap
            text: "Cada acceso abre o enfoca una aplicación. En «Aplicación» escribe el nombre de su archivo .desktop (por ejemplo firefox u org.kde.kate). Los accesos VENTANAS, JUEGOS ARRIBA, RELOJ, SOLO ARRIBA (apaga la pantalla de abajo, la de la Xbox) y MODO REMOTO (activa y desactiva el modo remoto; sin él, modo trabajo) no usan aplicación: déjala vacía." }
        Repeater {
            model: pagina.filas.length
            RowLayout {
                Layout.fillWidth: true
                QQC2.Label { text: (index < 9 ? "0" : "") + (index + 1) }
                QQC2.TextField { Layout.preferredWidth: 130; text: pagina.filas[index][0]; placeholderText: "Nombre"
                    onEditingFinished: if (text !== pagina.filas[index][0]) pagina.guardar(index, 0, text) }
                QQC2.TextField { Layout.fillWidth: true; text: pagina.filas[index][1]; placeholderText: "Aplicación"
                    onEditingFinished: if (text !== pagina.filas[index][1]) pagina.guardar(index, 1, text) }
                QQC2.ComboBox { model: Iconos.nombres; currentIndex: Math.max(0, Iconos.nombres.indexOf(pagina.filas[index][2]))
                    onActivated: pagina.guardar(index, 2, currentText) }
                QQC2.Button { icon.name: "list-remove"; onClicked: pagina.quitar(index) }
            }
        }
        QQC2.Button { text: "Añadir acceso"; icon.name: "list-add"; onClicked: pagina.anadir() }
    }
}

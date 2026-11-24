import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import "comun"
import "comun/Pal.js" as Pal
PlasmoidItem {
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    fullRepresentation: Item {
        Layout.minimumWidth: 64; Layout.minimumHeight: 64; Layout.fillWidth: true; Layout.fillHeight: true
        readonly property bool der: Plasmoid.configuration.derecha
        Rectangle { x: parent.der ? 64 : 0; y: 51; width: 2; height: 12; color: Rgb.neon }
        Rectangle { x: parent.der ? 54 : 0; y: 61; width: 12; height: 2; color: Rgb.neon }
    }
}

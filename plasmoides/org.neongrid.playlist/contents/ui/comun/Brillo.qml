// Brillo neón suave para aplicar con layer.effect.
import QtQuick
import QtQuick.Effects
MultiEffect {
    property color tono: Rgb.neon
    property real radio: 0.6
    shadowEnabled: true; shadowColor: tono; shadowBlur: radio; blurMax: 24
    shadowHorizontalOffset: 0; shadowVerticalOffset: 0; shadowOpacity: 0.9
    autoPaddingEnabled: true
}

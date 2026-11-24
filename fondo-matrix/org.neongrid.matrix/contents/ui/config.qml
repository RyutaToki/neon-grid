// Ajustes del fondo: Clic derecho en el escritorio > Configurar el escritorio y el fondo.
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: pagina
    property string cfg_Image
    property alias cfg_Intensidad: intensidad.value
    property alias cfg_Velocidad: velocidad.value

    QQC2.Button {
        Kirigami.FormData.label: "Imagen:"
        text: pagina.cfg_Image ? decodeURIComponent(pagina.cfg_Image.split("/").pop()) : "Elegir…"
        onClicked: selector.open()
    }
    FileDialog {
        id: selector
        nameFilters: ["Imágenes (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: pagina.cfg_Image = selectedFile.toString()
    }
    QQC2.Slider { id: intensidad; Kirigami.FormData.label: "Intensidad:"; from: 10; to: 100; stepSize: 5 }
    QQC2.SpinBox { id: velocidad; Kirigami.FormData.label: "Imágenes por segundo:"; from: 5; to: 30 }
}

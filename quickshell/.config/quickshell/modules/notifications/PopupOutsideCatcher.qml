import QtQuick
import Quickshell
import Quickshell.Wayland

// Fondo transparente que captura los clics fuera de los paneles que lo usan.
// Vive por debajo del panel (que está en Overlay) y solo se mapea cuando
// `active` es true, así que no bloquea nada cerrado.
PanelWindow {
    id: catcher

    required property var screen
    property bool active: false

    signal dismiss()

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusiveZone: 0
    surfaceFormat.opaque: false
    WlrLayershell.namespace: "flare_popup_catcher_" + screen.name
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    visible: active

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: catcher.dismiss()
    }
}

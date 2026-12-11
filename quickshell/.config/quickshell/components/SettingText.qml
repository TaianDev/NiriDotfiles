import QtQuick
import QtQuick.Controls
import "../core"
import "."

// Compact text field used by the settings panel.
Rectangle {
    id: root

    property alias text: field.text
    property string placeholder: ""
    signal accepted()
    signal textEdited(string text)

    implicitWidth: 160
    implicitHeight: 34
    radius: 17
    color: Theme.surfaceControlFillFor(Theme.settingsAccent)
    border.width: Theme.containerBorderWidth
    border.color: field.activeFocus
        ? Theme.settingsAccent
        : (Theme.glassMode
            ? Theme.surfaceControlBorderFor(Theme.settingsAccent)
            : Theme.outlineVariant)

    SurfaceHighlight { cornerRadius: parent.radius }

    TextField {
        id: field
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        padding: 0
        background: null
        color: Theme.inkSurf
        placeholderText: root.placeholder
        placeholderTextColor: Theme.inkSurfVar
        font.family: Theme.fontFamily
        font.pixelSize: 12
        selectByMouse: true
        onAccepted: root.accepted()
        onTextEdited: root.textEdited(text)
    }
}

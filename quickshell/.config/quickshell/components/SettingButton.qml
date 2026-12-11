import QtQuick
import "../core"
import "."

// Small pill button used by the settings panel.
Rectangle {
    id: root

    property string text: ""
    property bool primary: false
    signal clicked()

    implicitWidth: 132
    implicitHeight: 34
    radius: 17
    color: root.primary
        ? Theme.primary
        : Theme.surfaceControlFillFor(Theme.settingsAccent)
    border.width: root.primary ? 0 : Theme.surfaceBorderWidth
    border.color: root.primary
        ? "transparent"
        : Theme.surfaceControlBorderFor(Theme.settingsAccent)

    SurfaceHighlight { cornerRadius: parent.radius }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theme.hoverLayer()
        opacity: ma.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    AppText {
        anchors.centerIn: parent
        text: root.text
        color: root.primary ? Theme.inkPrim : Theme.inkSurf
        font.pixelSize: 12
        font.bold: root.primary
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: root.clicked()
    }
}

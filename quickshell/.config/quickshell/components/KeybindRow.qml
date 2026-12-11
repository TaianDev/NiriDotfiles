import QtQuick
import QtQuick.Layouts
import "../core"
import "."

// One keybind row: key chips on the left + a readable action label.
Rectangle {
    id: root

    property var keys: []
    property string action: ""

    implicitHeight: 40
    radius: 10
    color: Theme.surfaceFillPanel(Theme.settingsAccent)
    border.width: Theme.containerBorderWidth
    border.color: Theme.surfaceContainerBorderPanel(Theme.settingsAccent)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 12

        Row {
            Layout.preferredWidth: 200
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            Repeater {
                model: root.keys

                Rectangle {
                    required property string modelData
                    height: 22
                    width: chipText.implicitWidth + 12
                    radius: 6
                    color: Theme.surfaceActiveFill(Theme.settingsAccent)

                    AppText {
                        id: chipText
                        anchors.centerIn: parent
                        text: modelData
                        color: Theme.settingsAccent
                        font.pixelSize: 10
                        font.bold: true
                    }
                }
            }
        }

        AppText {
            Layout.fillWidth: true
            text: root.action
            color: Theme.inkSurf
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }
}

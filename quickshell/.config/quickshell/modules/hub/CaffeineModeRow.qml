import QtQuick
import QtQuick.Layouts
import "../../core"
import "../../components"

// Fila compacta con switch para los modos de Caffeine.
Rectangle {
    id: root

    property string title: ""
    property string description: ""
    property bool checked: false
    property color accent: Theme.primary

    signal toggled()

    implicitHeight: 54
    radius: 10
    color: root.checked
        ? Theme.alpha(root.accent, 0.12)
        : Theme.glassControlFill
    border.width: 1
    border.color: root.checked
        ? Theme.alpha(root.accent, 0.45)
        : Theme.glassControlBorder

    Accessible.role: Accessible.CheckBox
    Accessible.name: root.title
    Accessible.checked: root.checked

    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 9
        anchors.rightMargin: 9
        spacing: 8

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            AppText {
                Layout.fillWidth: true
                text: root.title
                color: Theme.inkSurf
                font.pixelSize: 11
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            AppText {
                Layout.fillWidth: true
                text: root.description
                color: Theme.inkSurfVar
                font.pixelSize: 9
                opacity: 0.7
                elide: Text.ElideRight
            }
        }

        Rectangle {
            id: track
            Layout.preferredWidth: 34
            Layout.preferredHeight: 18
            Layout.alignment: Qt.AlignVCenter
            radius: 9
            color: root.checked ? root.accent : Theme.outline

            Behavior on color { ColorAnimation { duration: 140 } }

            Rectangle {
                width: 14
                height: 14
                radius: 7
                y: 2
                x: root.checked ? 18 : 2
                color: Theme.inkPrim

                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}

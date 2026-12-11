import QtQuick
import QtQuick.Layouts
import "../core"
import "."

// A single Material You settings row: icon + title/description + a control on
// the right. Use `control: <item>` (default property) to place the control.
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string description: ""

    default property alias control: controlHost.data

    implicitHeight: 56
    radius: 14
    color: Theme.surfaceFillPanel(Theme.settingsAccent)
    border.width: Theme.containerBorderWidth
    border.color: Theme.surfaceContainerBorderPanel(Theme.settingsAccent)

    SurfaceHighlight { cornerRadius: parent.radius }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 12
        spacing: 12

        SvgIcon {
            visible: root.icon !== ""
            source: root.icon !== "" ? AppPaths.iconsDir + root.icon : ""
            size: 16
            tint: Theme.settingsAccent
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            AppText {
                text: root.title
                color: Theme.inkSurf
                font.pixelSize: 12
            }

            AppText {
                visible: root.description !== ""
                text: root.description
                color: Theme.inkSurfVar
                font.pixelSize: 10
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        Item {
            id: controlHost
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: childrenRect.width
            implicitHeight: childrenRect.height
        }
    }
}

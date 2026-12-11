import QtQuick
import QtQuick.Layouts
import "../core"
import "."

// Clickable settings row that opens a sub-page (trailing chevron), or a
// "‹ Back" row when `back` is set.
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string description: ""
    property bool back: false

    signal clicked()

    implicitHeight: root.back ? 40 : 54
    radius: 14
    color: root.back
        ? (ma.containsMouse ? Theme.surfaceHoverPanel(Theme.settingsAccent) : "transparent")
        : (ma.containsMouse
            ? Theme.surfaceHoverPanel(Theme.settingsAccent)
            : Theme.surfaceFillPanel(Theme.settingsAccent))
    border.width: root.back ? 0 : Theme.containerBorderWidth
    border.color: Theme.surfaceContainerBorderPanel(Theme.settingsAccent)
    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 12
        spacing: 12

        SvgIcon {
            visible: root.icon !== "" && !root.back
            source: root.icon !== "" ? AppPaths.iconsDir + root.icon : ""
            size: 16
            tint: Theme.settingsAccent
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            AppText {
                text: root.back ? "\u2039  Back" : root.title
                color: root.back ? Theme.settingsAccent : Theme.inkSurf
                font.pixelSize: 12
                font.bold: root.back
            }

            AppText {
                visible: root.description !== "" && !root.back
                text: root.description
                color: Theme.inkSurfVar
                font.pixelSize: 10
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        AppText {
            visible: !root.back
            text: "\u203a"
            color: Theme.inkSurfVar
            font.pixelSize: 16
            Layout.alignment: Qt.AlignVCenter
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

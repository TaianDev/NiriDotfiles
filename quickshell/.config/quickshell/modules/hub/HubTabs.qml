import QtQuick
import QtQuick.Layouts
import "../../core"
import "../../components"

// Selector de sección del hub: Home / Date / Tasks / Settings.
// Inactivas en glass; la activa conserva el relleno plano de Material You.
Item {
    id: root

    property int current: 0
    signal sectionSelected(int section)
    signal closeRequested()

    implicitHeight: 30

    readonly property var sections: [
        { label: "Home", icon: "home.svg", accent: Theme.glassAccentHome },
        { label: "Date", icon: "calendar.svg", accent: Theme.glassAccentCalendar },
        { label: "Tasks", icon: "tasks.svg", accent: Theme.glassAccentTasks },
        { label: "Settings", icon: "settings.svg", accent: Theme.glassAccentSettings }
    ]

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Repeater {
            model: root.sections

            Rectangle {
                id: tab
                required property var modelData
                required property int index
                readonly property color tabAccent: index === 1 ? Theme.glassAccentCalendar
                    : index === 2 ? Theme.glassAccentTasks
                    : index === 3 ? Theme.glassAccentSettings
                    : Theme.glassAccentHome

                width: row.implicitWidth + 22
                height: 30
                radius: 15
                color: "transparent"

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    opacity: index === root.current ? 0 : 1
                    color: Theme.surfaceControlFillFor(tabAccent)
                    border.width: Theme.surfaceBorderWidth
                    border.color: Theme.surfaceControlBorderFor(tabAccent)
                    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Theme.surfaceActiveFill(tabAccent)
                    border.width: Theme.surfaceBorderWidth
                    border.color: Theme.surfaceActiveBorder(tabAccent)
                    opacity: index === root.current ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Theme.surfaceHoverFor(tabAccent)
                    opacity: ma.containsMouse && index !== root.current ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }

                RowLayout {
                    id: row
                    anchors.centerIn: parent
                    spacing: 6

                    SvgIcon {
                        source: AppPaths.iconsDir + modelData.icon
                        size: 14
                        tint: index === root.current ? tabAccent : Theme.inkSurfVar
                    }

                    AppText {
                        text: modelData.label
                        color: index === root.current ? Theme.inkSurf : Theme.inkSurfVar
                        font.pixelSize: 12
                        font.weight: index === root.current ? Font.DemiBold : Font.Normal
                    }
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.sectionSelected(index)
                }
            }
        }
    }
}

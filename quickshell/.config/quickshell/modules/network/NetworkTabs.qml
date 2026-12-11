import QtQuick
import QtQuick.Layouts
import "../../core"
import "../../components"

// Tabs del menú de red. Misma geometría y glass que las del hub.
Item {
    id: root

    property int current: 0
    signal tabSelected(int tab)

    implicitHeight: 30

    readonly property var tabs: [
        { label: "Wi-Fi", icon: "wifi-full1.svg", accent: Theme.glassAccentWifi },
        { label: "Bluetooth", icon: "bluetooth.svg", accent: Theme.glassAccentBluetooth },
        { label: "VPN", icon: "globe.svg", accent: Theme.glassAccentVpn }
    ]

    Row {
        anchors.centerIn: parent
        spacing: 8

        Repeater {
            model: root.tabs

            Rectangle {
                required property var modelData
                required property int index
                readonly property color tabAccent: index === 1 ? Theme.glassAccentBluetooth
                    : index === 2 ? Theme.glassAccentVpn
                    : Theme.glassAccentWifi

                width: tabRow.implicitWidth + 22
                height: 30
                radius: 15
                color: "transparent"

                // Fondo glass de las inactivas.
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    opacity: index === root.current ? 0 : 1
                    color: Theme.surfaceControlFillFor(tabAccent)
                    border.width: Theme.surfaceBorderWidth
                    border.color: Theme.surfaceControlBorderFor(tabAccent)
                    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }

                // Activa: relleno y borde del acento de la pestaña.
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Theme.surfaceActiveFill(tabAccent)
                    border.width: Theme.surfaceBorderWidth
                    border.color: Theme.surfaceActiveBorder(tabAccent)
                    opacity: index === root.current ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }

                // Hover tenue sobre las inactivas.
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: Theme.surfaceHoverFor(tabAccent)
                    opacity: ma.containsMouse && index !== root.current ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }

                RowLayout {
                    id: tabRow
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
                    onClicked: root.tabSelected(index)
                }
            }
        }
    }
}

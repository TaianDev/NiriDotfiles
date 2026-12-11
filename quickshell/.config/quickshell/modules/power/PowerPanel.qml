pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../core"
import "../../services"
import "../../components"
import "../../components/shell"

// Menú de energía sobre el mismo shell de morph derecho que notificaciones
// y asistente: entra y sale como un toast pegado al borde.
RightMorphPanel {
    id: panel

    open: SessionService.panelOpen
    popupId: PopupManager.powerId
    panelNamespace: "flare_power"
    panelWidth: 176
    panelHeight: 312
    panelMaxHeight: 312
    panelColor: Theme.surfacePanelFor(Theme.primary)

    property int currentIndex: 0

    // Colores sólidos: los botones no usan glass ni transparencia en ningún tema.
    readonly property var actions: [
        { label: "Lock", icon: "lock.svg", accent: Theme.primary, action: "lock" },
        { label: "Logout", icon: "logout.svg", accent: Theme.secondary, action: "logout" },
        { label: "Power Off", icon: "power.svg", accent: Theme.error, action: "poweroff" },
        { label: "Suspend", icon: "sleep.svg", accent: Theme.tertiary, action: "sleep" },
        { label: "Reboot", icon: "refresh.svg", accent: Theme.primary, action: "reboot" }
    ]

    function moveSelection(delta) {
        const count = panel.actions.length
        if (count === 0)
            return
        panel.currentIndex = (panel.currentIndex + delta + count) % count
    }

    function activate(index) {
        const item = panel.actions[index]
        if (!item)
            return
        SessionService.closePanel()
        Qt.callLater(() => {
            switch (item.action) {
            case "lock": SessionService.lock(); break
            case "logout": SessionService.logout(); break
            case "poweroff": SessionService.poweroff(); break
            case "sleep": SessionService.sleep(); break
            case "reboot": SessionService.reboot(); break
            }
        })
    }

    onOpenChanged: {
        if (panel.open)
            panel.currentIndex = 0
    }

    Item {
        id: body
        anchors.fill: parent
        focus: true

        Keys.priority: Keys.BeforeItem
        Keys.onUpPressed: (event) => {
            event.accepted = true
            panel.moveSelection(-1)
        }
        Keys.onDownPressed: (event) => {
            event.accepted = true
            panel.moveSelection(1)
        }
        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                panel.moveSelection((event.key === Qt.Key_Backtab
                    || (event.modifiers & Qt.ShiftModifier)) ? -1 : 1)
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space) {
                panel.activate(panel.currentIndex)
                event.accepted = true
            }
        }

        // RightMorphPanel enfoca su host al abrir; recuperamos el foco cuando
        // termina el morph para que las flechas y Tab funcionen de inmediato.
        Connections {
            target: panel
            function onExpandedChanged() {
                if (panel.expanded)
                    Qt.callLater(body.forceActiveFocus)
            }
        }

        Timer {
            interval: 420
            running: panel.open
            repeat: false
            onTriggered: body.forceActiveFocus()
        }

        Item {
            anchors.fill: parent
            anchors.margins: 10

            ColumnLayout {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                spacing: 8

                Repeater {
                    model: panel.actions

                    delegate: Rectangle {
                        id: button
                        required property var modelData
                        required property int index

                        readonly property bool selected: index === panel.currentIndex
                        readonly property bool hovered: buttonMa.containsMouse

                        Layout.fillWidth: true
                        Layout.preferredHeight: 52
                        radius: 12
                        scale: (selected || hovered) ? 1.03 : 1.0
                        color: selected
                            ? Theme.mix(Theme.surfaceContainerHigh, modelData.accent,
                                Theme.isLight ? 0.18 : 0.22)
                            : hovered
                            ? Theme.mix(Theme.surfaceContainerHigh, modelData.accent,
                                Theme.isLight ? 0.14 : 0.16)
                            : Theme.mix(Theme.surfaceContainerHigh, modelData.accent,
                                Theme.isLight ? 0.09 : 0.11)
                        border.width: 1
                        border.color: selected
                            ? Theme.alpha(modelData.accent, 0.55)
                            : Theme.outlineVariant

                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 10
                            spacing: 8

                            Rectangle {
                                Layout.preferredWidth: 28
                                Layout.preferredHeight: 28
                                Layout.alignment: Qt.AlignVCenter
                                radius: 8
                                color: Theme.mix(Theme.surfaceContainerHigh, modelData.accent,
                                    Theme.isLight ? 0.16 : 0.20)

                                SvgIcon {
                                    anchors.centerIn: parent
                                    source: AppPaths.iconsDir + modelData.icon
                                    size: 16
                                    tint: modelData.accent
                                }
                            }

                            AppText {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                text: modelData.label
                                color: Theme.inkSurf
                                font.pixelSize: 12
                                font.weight: button.selected ? Font.DemiBold : Font.Medium
                                elide: Text.ElideRight
                            }

                            SvgIcon {
                                Layout.alignment: Qt.AlignVCenter
                                source: AppPaths.iconsDir + "pin.svg"
                                size: 14
                                tint: modelData.accent
                                opacity: (button.selected || button.hovered) ? 0.8 : 0.5
                            }
                        }

                        MouseArea {
                            id: buttonMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: panel.currentIndex = index
                            onClicked: panel.activate(index)
                        }
                    }
                }
            }
        }
    }
}

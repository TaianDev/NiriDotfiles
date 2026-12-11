import QtQuick
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../core"
import "../../services"
import "../../components"
import "./widgets"
import "../assistant"
import "../power"
import "../notifications"
import "../network"
import "../network/popup"
import "../date"
import "../music"
import "../hub"
import "../tray"
import "../focused-window"

PanelWindow {
    id: flareBar

    required property var modelData

    screen: modelData

    readonly property string primaryMonitorName: "HDMI-A-1"
    readonly property bool isPrimary: modelData.name === primaryMonitorName
    readonly property bool isFocused: {
        const active = NiriData.activeOutput
        return active !== "" ? active === modelData.name
                             : modelData.name === flareBar.primaryMonitorName
    }
    readonly property int barHeight: 40
    readonly property int flareRadius: 20
    readonly property int edgeMargin: 10
    readonly property int sectionSpacing: 10
    readonly property int barPopupGap: 8

    readonly property real barPopupTopY: {
        const ref = dateWidget
        const pos = ref.mapToItem(flareBar.contentItem, 0, ref.height)
        return pos.y + barPopupGap
    }

    anchors { top: true; left: true; right: true }
    implicitHeight: barHeight + flareRadius + 13
    exclusiveZone: barHeight
    WlrLayershell.namespace: "flare_bar_" + modelData.name
    WlrLayershell.keyboardFocus: dateWidget.timerKeyMode
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None
    color: "transparent"
    mask: Region { item: mainBody }

    function focusTimerKeys() {
        Qt.callLater(() => timerKeyHost.forceActiveFocus())
    }

    Item {
        id: timerKeyHost
        focus: dateWidget.timerKeyMode
        Keys.onPressed: event => hub.handleDateTabKey(event)
    }

    Item {
        id: barShadowHost
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: flareBar.barHeight + flareBar.flareRadius

        Rectangle {
            id: mainBody
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: flareBar.barHeight

            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.background }
                GradientStop { position: 1.0; color: Theme.panelShade }
            }
        }

        Shape {
            anchors.top: mainBody.bottom
            anchors.left: parent.left
            width: flareBar.flareRadius; height: flareBar.flareRadius
            antialiasing: true
            layer.enabled: true; layer.samples: 8
            ShapePath {
                fillColor: Theme.panelShade; strokeWidth: 0
                startX: 0; startY: 0
                PathLine { x: flareBar.flareRadius; y: 0 }
                PathQuad { x: 0; y: flareBar.flareRadius; controlX: 0; controlY: 0 }
            }
        }

        Shape {
            anchors.top: mainBody.bottom
            anchors.right: parent.right
            width: flareBar.flareRadius; height: flareBar.flareRadius
            antialiasing: true
            layer.enabled: true; layer.samples: 8
            ShapePath {
                fillColor: Theme.panelShade; strokeWidth: 0
                startX: 0; startY: 0
                PathQuad {
                    x: flareBar.flareRadius; y: flareBar.flareRadius
                    controlX: flareBar.flareRadius; controlY: 0
                }
                PathLine { x: flareBar.flareRadius; y: 0 }
                PathLine { x: 0; y: 0 }
            }
        }
    }

    // Sombra densa cercana (contact shadow)
    DropShadow {
        anchors.fill: barShadowHost
        horizontalOffset: 0; verticalOffset: 2
        radius: 4; samples: 8
        color: Qt.rgba(0, 0, 0, Theme.isLight ? 0.22 : 0.45)
        source: barShadowHost
        transparentBorder: true
    }

    // Sombra suave separada (ambient shadow)
    DropShadow {
        anchors.fill: barShadowHost
        horizontalOffset: 0; verticalOffset: 5
        radius: 14; samples: 22
        color: Qt.rgba(0, 0, 0, Theme.isLight ? 0.14 : 0.3)
        source: barShadowHost
        transparentBorder: true
    }

    Item {
        id: barContent
        z: 1
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: flareBar.barHeight
        anchors.leftMargin: flareBar.edgeMargin
        anchors.rightMargin: flareBar.edgeMargin

        // ── Shared DateWidget (single instance) ──
        DateWidget {
            id: dateWidget
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            hostWindow: flareBar
        }

        // ═══════════════════════════════════════════════════════
        // SECONDARY MONITOR — unchanged
        // ═══════════════════════════════════════════════════════
        Item {
            visible: !flareBar.isPrimary
            anchors.fill: parent

            Row {
                id: leftRowSec
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: flareBar.sectionSpacing

                FedoraLogo { }

                WorkspacePills {
                    outputName: flareBar.modelData.name
                    primaryMonitorName: flareBar.primaryMonitorName
                    visible: SettingsService.barWorkspaces
                }

                Loader {
                    active: true
                    visible: SettingsService.barSystem
                    sourceComponent: SystemPill { }
                }
            }

            Row {
                id: rightRowSec
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: flareBar.sectionSpacing

                Loader {
                    active: true
                    visible: SettingsService.barBattery
                    sourceComponent: compBatteryPill
                }

                NetworkPill {
                    id: networkPillSec
                    hostWindow: flareBar
                    visible: SettingsService.barNetwork
                }

                PowerPill { visible: SettingsService.barPower }
            }
        }

        // ═══════════════════════════════════════════════════════
        // PRIMARY MONITOR — new layout
        // ═══════════════════════════════════════════════════════
        Item {
            visible: flareBar.isPrimary
            anchors.fill: parent

            // ── LEFT EDGE ──
            FocusedWindow {
                anchors.left: parent.left
                anchors.leftMargin: 15
                anchors.verticalCenter: parent.verticalCenter
                visible: SettingsService.barFocusedWindow
            }

            // ── RIGHT EDGE ──
            Row {
                id: rightEdgeRow
                anchors.right: parent.right
                anchors.rightMargin: 15
                anchors.verticalCenter: parent.verticalCenter
                spacing: flareBar.sectionSpacing

                // ── RIGHT EDGE ──
                KeyboardPill { visible: SettingsService.barKeyboard }
                NotificationPill { visible: SettingsService.barNotification }
                AssistantPill { visible: SettingsService.barAssistant }
                ScreenshotPill { visible: SettingsService.barScreenshot }
                PowerPill { visible: SettingsService.barPower }
            }

            // ── LEFT of the Date ──
            Row {
                id: centerLeftRow
                x: dateWidget.x - width - flareBar.sectionSpacing
                y: dateWidget.y + (dateWidget.height - height) / 2
                spacing: flareBar.sectionSpacing

                TrayWidget {
                    id: trayWidgetPri
                    hostWindow: flareBar
                    visible: SettingsService.barTray
                    iconSize: SettingsService.trayIconSize
                }

                WorkspacePills {
                    outputName: flareBar.modelData.name
                    primaryMonitorName: flareBar.primaryMonitorName
                    visible: SettingsService.barWorkspaces
                }

                Item {
                    id: musicSlotPri
                    visible: SettingsService.barMusic
                    width: musicPri.implicitWidth
                    height: musicPri.implicitHeight

                    MusicWidget {
                        id: musicPri
                        anchors.centerIn: parent
                        // Fixed title width: the pill never grows/shrinks with
                        // the track (in repose or while the marquee scrolls).
                        availableTitleWidth: 96
                    }
                }

                BatteryPill { visible: SettingsService.barBattery }
            }

            // ── RIGHT of the Date ──
            Row {
                id: centerRightRow
                x: dateWidget.x + dateWidget.width + flareBar.sectionSpacing
                y: dateWidget.y + (dateWidget.height - height) / 2
                spacing: flareBar.sectionSpacing

                SystemPill { visible: SettingsService.barSystem }

                NetworkPill {
                    id: networkPillPri
                    hostWindow: flareBar
                    visible: SettingsService.barNetwork
                }
            }
        }
    }

    Component { id: compBatteryPill; BatteryPill { } }

    // Menú unificado (Home / Date / Task) sobre MorphMenu.
    HubMenu {
        id: hub
        hostWindow: flareBar
        defaultAnchor: dateWidget
        dateWidgetRef: dateWidget
    }

    // Menú independiente de música, anclado a la píldora de música.
    MusicMenu {
        id: musicMenu
        hostWindow: flareBar
        widgetRef: musicPri
    }

    // Menú independiente de red, anclado a la píldora de red de cada monitor.
    NetworkMenu {
        id: networkMenu
        hostWindow: flareBar
        widgetRef: flareBar.isPrimary ? networkPillPri : networkPillSec
    }

    // Captura los clics fuera del panel de notificaciones o del asistente.
    PopupOutsideCatcher {
        screen: flareBar.modelData
        active: NotificationService.panelOpen || AssistantService.panelOpen
            || SessionService.panelOpen
        onDismiss: PopupManager.closeActive()
    }

    // IPC del menú de música (solo en la pantalla principal).
    Loader {
        active: flareBar.isPrimary
        sourceComponent: Item {
            IpcHandler {
                target: "music_menu"

                function toggle(): void { musicPri.togglePopup() }
                function open(): void {
                    if (!musicPri.isOpened)
                        musicPri.togglePopup()
                }
                function close(): void { musicPri.isOpened = false }
                function media(): void { musicMenu.tab = 0 }
                function audio(): void { musicMenu.tab = 1 }
                function nextPlayer(): void { MediaService.cycle(1) }
                function previousPlayer(): void { MediaService.cycle(-1) }
            }
        }
    }

    Loader {
        active: flareBar.isPrimary
        sourceComponent: Item {
            IpcHandler {
                target: "network_menu"

                function toggle(): void {
                    if (networkPillPri.isOpened)
                        networkPillPri.isOpened = false
                    else
                        networkPillPri.togglePopup()
                }
                function open(): void {
                    if (!networkPillPri.isOpened)
                        networkPillPri.togglePopup()
                }
                function close(): void {
                    if (PopupManager.activeId.indexOf(PopupManager.networkId + ":") === 0)
                        PopupManager.closeActive()
                    else
                        networkPillPri.isOpened = false
                }
                function wifi(): void {
                    if (!networkPillPri.isOpened)
                        networkPillPri.togglePopup()
                    networkMenu.tab = 0
                }
                function bluetooth(): void {
                    if (!networkPillPri.isOpened)
                        networkPillPri.togglePopup()
                    networkMenu.tab = 1
                }
                function vpn(): void {
                    if (!networkPillPri.isOpened)
                        networkPillPri.togglePopup()
                    networkMenu.tab = 2
                }
                function refresh(): void {
                    NetworkBackend.refresh()
                    VpnBackend.refresh()
                }
            }

            TrayPopup {
                hostWindow: flareBar
                widgetRef: trayWidgetPri
            }
            NotificationPanel {
                screen: flareBar.modelData
            }
            AssistantPanel {
                screen: flareBar.modelData
            }
            PowerPanel {
                screen: flareBar.modelData
            }
            NotificationPopups {
                screen: flareBar.modelData
                barPopupTopY: flareBar.barPopupTopY
            }
        }
    }
}

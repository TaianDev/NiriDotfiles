import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../core"
import "../../services"
import "../../components"
import "../../components/shell"
import "."

// Independent network menu: concave panel anchored to the network pill.
// Wi-Fi, Bluetooth and VPN share the same panel, with a crossfade and an
// animated size change exactly like the music menu.
MorphMenu {
    id: menu

    property var hostWindow: null
    property var widgetRef: null
    property int tab: 0
    // Tabs instantiated on first access; Wi-Fi (0) is always loaded.
    property int loadedTabs: 1

    onTabChanged: menu.loadedTabs |= (1 << menu.tab)

    readonly property string popupId: PopupManager.networkId + ":"
        + (menu.screen ? menu.screen.name : "none")

    open: menu.widgetRef ? menu.widgetRef.isOpened : false
    screen: menu.hostWindow ? menu.hostWindow.screen : null
    anchorBottom: 0
    concaveTop: 12
    cornerBottom: 16

    expandedWidth: {
        var screenW = menu.screen ? menu.screen.width : 1280
        return Math.max(320, Math.min(520, screenW - 24))
    }
    expandedHeight: {
        var screenH = menu.screen ? menu.screen.height : 900
        var desired = menu.tab === 0 ? 540
            : menu.tab === 1 ? 440 : 390
        return Math.max(300, Math.min(desired, screenH - 110))
    }

    onRequestClose: if (menu.widgetRef) menu.widgetRef.isOpened = false

    // mapToItem is not reactive by itself; referencing the transform keeps the
    // collapsed rect in sync while the bar layout settles.
    TransformWatcher {
        id: anchorWatch
        a: menu.hostWindow ? menu.hostWindow.contentItem : null
        b: menu.widgetRef
        commonParent: null
    }

    collapsedRect: {
        anchorWatch.transform
        var widget = menu.widgetRef
        var host = menu.hostWindow
        if (!widget || !host || !host.contentItem)
            return Qt.rect(0, 0, 0, 0)
        var pos = widget.mapToItem(host.contentItem, 0, 0)
        return Qt.rect(Math.round(pos.x), 0, widget.width, widget.height)
    }

    PopupEscCapture {
        active: menu.open
        popupId: menu.popupId

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            NetworkTabs {
                Layout.fillWidth: true
                current: menu.tab
                onTabSelected: tab => menu.tab = tab
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Item {
                    id: wifiWrap
                    anchors.fill: parent
                    visible: menu.open && (menu.tab === 0 || wifiWrap.opacity > 0.01)
                    enabled: menu.tab === 0
                    opacity: menu.tab === 0 ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    WifiTab {
                        anchors.fill: parent
                        visible: wifiWrap.visible
                    }
                }

                Item {
                    id: bluetoothWrap
                    anchors.fill: parent
                    visible: menu.open && (menu.tab === 1 || bluetoothWrap.opacity > 0.01)
                    enabled: menu.tab === 1
                    opacity: menu.tab === 1 ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    Loader {
                        anchors.fill: parent
                        active: (menu.loadedTabs & 2) !== 0
                        sourceComponent: BluetoothTab {
                            anchors.fill: parent
                            visible: bluetoothWrap.visible
                        }
                    }
                }

                Item {
                    id: vpnWrap
                    anchors.fill: parent
                    visible: menu.open && (menu.tab === 2 || vpnWrap.opacity > 0.01)
                    enabled: menu.tab === 2
                    opacity: menu.tab === 2 ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    Loader {
                        anchors.fill: parent
                        active: (menu.loadedTabs & 4) !== 0
                        sourceComponent: VpnTab {
                            anchors.fill: parent
                            visible: vpnWrap.visible
                        }
                    }
                }
            }
        }
    }
}

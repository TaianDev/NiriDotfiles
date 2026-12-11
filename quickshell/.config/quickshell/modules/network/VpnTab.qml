import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../core"
import "../../services"
import "../../components"
import "."

// VPN tab: WireGuard tunnels managed by NetworkManager, with optional live
// handshake/traffic stats when `wg show` is readable without root.
Item {
    id: root

    property string iconsPath: AppPaths.iconsDir
    readonly property var tunnels: VpnBackend.tunnels
    readonly property int activeCount: VpnBackend.activeCount

    function formatBytes(bytes) {
        var value = Number(bytes ?? 0)
        if (!isFinite(value) || value < 1)
            return "0 B"
        if (value < 1024)
            return Math.round(value) + " B"
        if (value < 1048576)
            return (value / 1024).toFixed(1) + " KB"
        if (value < 1073741824)
            return (value / 1048576).toFixed(1) + " MB"
        return (value / 1073741824).toFixed(2) + " GB"
    }

    function handshakeLabel(epoch) {
        var value = Number(epoch ?? 0)
        if (!isFinite(value) || value <= 0)
            return "Awaiting handshake"
        var seconds = Math.max(0, Math.floor(Date.now() / 1000 - value))
        if (seconds < 60)
            return "Handshake <1 min"
        if (seconds < 3600)
            return "Handshake " + Math.floor(seconds / 60) + " min"
        if (seconds < 86400)
            return "Handshake " + Math.floor(seconds / 3600) + " h"
        return "Handshake " + Math.floor(seconds / 86400) + " d"
    }

    function hasStats(tunnel) {
        return tunnel && (tunnel.handshake > 0 || tunnel.rx > 0 || tunnel.tx > 0)
    }

    onVisibleChanged: {
        if (visible) {
            VpnBackend.refresh()
            VpnBackend.clearError()
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.visible && !VpnBackend.busy
        onTriggered: VpnBackend.refresh()
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.surfaceFillFor(Theme.glassAccentVpn)
        border.width: Theme.containerBorderWidth
        border.color: Theme.surfaceContainerBorderFor(Theme.glassAccentVpn)

        SurfaceHighlight { cornerRadius: parent.radius }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        NetworkCard {

            accent: Theme.glassAccentVpn
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            visible: VpnBackend.error !== ""
            danger: true

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 8

                SvgIcon {
                    source: root.iconsPath + "globe.svg"
                    size: 14
                    tint: Theme.softError
                }

                AppText {
                    Layout.fillWidth: true
                    text: VpnBackend.error
                    color: Theme.softError
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }

                NetworkActionButton {
                    label: "Dismiss"
                    onClicked: VpnBackend.clearError()
                }
            }
        }

        NetworkCard {

            accent: Theme.glassAccentVpn
            Layout.fillWidth: true
            Layout.preferredHeight: 70

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                NetworkIconBadge {
                    icon: root.iconsPath + "globe.svg"
                    accent: root.activeCount > 0 ? Theme.glassAccentVpn : Theme.inkSurfVar
                    size: 38
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    AppText {
                        text: "WireGuard"
                        color: Theme.inkSurf
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    AppText {
                        Layout.fillWidth: true
                        text: root.activeCount > 0
                            ? root.activeCount + (root.activeCount === 1 ? " tunnel active" : " tunnels active")
                            : root.tunnels.length > 0
                                ? "No active tunnel"
                                : "No tunnels configured"
                        color: root.activeCount > 0 ? Theme.softTertiary : Theme.inkSurfVar
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }

                    AppText {
                        text: "Managed by NetworkManager"
                        color: Theme.inkSurfVar
                        opacity: 0.70
                        font.pixelSize: 9
                    }
                }

                NetworkActionButton {
                    label: VpnBackend.loading ? "Refreshing…" : "Refresh"
                    icon: root.iconsPath + "refresh.svg"
                    enabled: !VpnBackend.busy
                    onClicked: {
                        VpnBackend.clearError()
                        VpnBackend.refresh()
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            AppText {
                text: "Tunnels"
                color: Theme.inkSurf
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }

            AppText {
                text: root.tunnels.length > 0 ? String(root.tunnels.length) : ""
                color: Theme.inkSurfVar
                opacity: 0.7
                font.pixelSize: 9
            }

            Item { Layout.fillWidth: true }

            AppText {
                text: "nmcli · WireGuard"
                color: Theme.inkSurfVar
                opacity: 0.5
                font.pixelSize: 9
            }
        }

        NetworkCard {

            accent: Theme.glassAccentVpn
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            ScrollView {
                id: scroll
                anchors.fill: parent
                anchors.margins: 6
                contentWidth: availableWidth
                clip: true

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 3

                    contentItem: Rectangle {
                        implicitWidth: 3
                        radius: 2
                        color: Theme.alpha(Theme.glassAccentVpn, 0.45)
                    }

                    background: Item { }
                }

                Column {
                    id: tunnelColumn
                    width: scroll.availableWidth
                    spacing: 2

                    Repeater {
                        model: root.tunnels

                        Rectangle {
                            id: tunnelRow
                            required property var modelData

                            width: tunnelColumn.width
                            height: 76
                            radius: 9
                            color: modelData.active
                                ? Theme.surfaceActiveFill(Theme.glassAccentVpn)
                                : (rowMa.containsMouse ? Theme.hoverLayer() : "transparent")
                            Behavior on color { ColorAnimation { duration: 120 } }

                            MouseArea {
                                id: rowMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.ArrowCursor
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 6
                                spacing: 9

                                NetworkIconBadge {
                                    icon: root.iconsPath + "globe.svg"
                                    accent: modelData.active ? Theme.glassAccentVpn : Theme.inkSurfVar
                                    size: 32
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        AppText {
                                            Layout.fillWidth: true
                                            text: modelData.name
                                            color: modelData.active ? Theme.softTertiary : Theme.inkSurf
                                            font.pixelSize: 11
                                            font.weight: modelData.active ? Font.DemiBold : Font.Medium
                                            elide: Text.ElideRight
                                        }

                                        Rectangle {
                                            Layout.preferredWidth: stateText.implicitWidth + 12
                                            Layout.preferredHeight: 17
                                            radius: 9
                                            color: modelData.active
                                                ? Theme.surfaceActiveFill(Theme.glassAccentVpn)
                                                : Theme.alpha(Theme.outline, 0.14)
                                            border.width: modelData.active ? Theme.surfaceBorderWidth : 0
                                            border.color: Theme.surfaceActiveBorder(Theme.glassAccentVpn)

                                            AppText {
                                                id: stateText
                                                anchors.centerIn: parent
                                                text: modelData.active ? "Active" : "Inactive"
                                                color: modelData.active ? (Theme.glassMode ? Theme.glassAccentVpn : Theme.inkTerCont) : Theme.inkSurfVar
                                                font.pixelSize: 8
                                                font.weight: Font.DemiBold
                                            }
                                        }
                                    }

                                    AppText {
                                        Layout.fillWidth: true
                                        text: (modelData.device !== "" ? modelData.device : "No interface")
                                            + (modelData.endpoint !== "" ? " · " + modelData.endpoint : "")
                                        color: Theme.inkSurfVar
                                        opacity: 0.68
                                        font.pixelSize: 9
                                        elide: Text.ElideRight
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        visible: modelData.active

                                        AppText {
                                            text: root.handshakeLabel(modelData.handshake)
                                            color: Theme.inkSurfVar
                                            opacity: 0.72
                                            font.pixelSize: 9
                                        }

                                        Row {
                                            visible: root.hasStats(modelData)
                                            spacing: 3
                                            SvgIcon {
                                                source: root.iconsPath + "receive.svg"
                                                size: 9
                                                tint: Theme.softTertiary
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                            AppText {
                                                text: root.formatBytes(modelData.rx)
                                                color: Theme.softTertiary
                                                font.pixelSize: 9
                                            }
                                        }

                                        Row {
                                            visible: root.hasStats(modelData)
                                            spacing: 3
                                            SvgIcon {
                                                source: root.iconsPath + "transmit.svg"
                                                size: 9
                                                tint: Theme.softSecondary
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                            AppText {
                                                text: root.formatBytes(modelData.tx)
                                                color: Theme.softSecondary
                                                font.pixelSize: 9
                                            }
                                        }
                                    }
                                }

                                NetworkActionButton {
                                    label: modelData.active ? "Disconnect" : "Connect"
                                    accent: !modelData.active
                                    danger: modelData.active
                                    enabled: !VpnBackend.busy
                                    onClicked: {
                                        if (modelData.active)
                                            VpnBackend.disconnectTunnel(modelData.name)
                                        else
                                            VpnBackend.connectTunnel(modelData.name)
                                    }
                                }
                            }
                        }
                    }

                    Column {
                        width: tunnelColumn.width
                        height: 148
                        visible: root.tunnels.length === 0
                        spacing: 8
                        topPadding: 26

                        SvgIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            source: root.iconsPath + "globe.svg"
                            size: 26
                            tint: Theme.inkSurfVar
                            opacity: 0.65
                        }

                        AppText {
                            width: parent.width
                            text: "No WireGuard tunnels"
                            color: Theme.inkSurf
                            horizontalAlignment: Text.AlignHCenter
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }

                        AppText {
                            width: parent.width
                            text: "Import a profile in NetworkManager and it will show up here."
                            color: Theme.inkSurfVar
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            font.pixelSize: 9
                            opacity: 0.7
                        }

                        AppText {
                            width: parent.width
                            text: "nmcli connection import type wireguard file <config>"
                            color: Theme.inkSurfVar
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WrapAnywhere
                            font.pixelSize: 8
                            font.family: "monospace"
                            opacity: 0.5
                        }
                    }
                }
            }
        }
    }
}

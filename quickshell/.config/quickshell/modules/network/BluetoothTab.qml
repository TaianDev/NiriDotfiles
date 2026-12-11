import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Bluetooth
import "../../core"
import "../../components"
import "."

// Bluetooth tab: adapter power, discovery and the usual device actions.
Item {
    id: root

    property string iconsPath: AppPaths.iconsDir
    property var devices: []
    property bool scanning: false
    property string pendingConnect: ""
    property string pendingForget: ""
    property string error: ""

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool enabled: root.adapter?.enabled ?? false
    readonly property string adapterName: root.adapter?.name ?? "Bluetooth"

    function sameDevices(a, b) {
        if (a.length !== b.length)
            return false
        for (var i = 0; i < a.length; i++) {
            if (a[i].name !== b[i].name ||
                a[i].address !== b[i].address ||
                a[i].connected !== b[i].connected ||
                a[i].paired !== b[i].paired ||
                a[i].pairing !== b[i].pairing ||
                a[i].battery !== b[i].battery)
                return false
        }
        return true
    }

    function refreshDevices() {
        var list = []
        var current = Bluetooth.defaultAdapter
        if (current && current.enabled) {
            var values = current.devices.values
            for (var i = 0; i < values.length; i++) {
                var device = values[i]
                if (!device.name || device.name === "")
                    continue
                list.push({
                    name: device.name,
                    address: device.address ?? "",
                    connected: device.connected ?? false,
                    paired: device.paired ?? false,
                    pairing: device.pairing ?? false,
                    battery: device.batteryAvailable ? device.battery : -1
                })
            }
            list.sort(function (a, b) {
                if (a.connected !== b.connected)
                    return a.connected ? -1 : 1
                if (a.paired !== b.paired)
                    return a.paired ? -1 : 1
                return a.name.localeCompare(b.name)
            })
        }
        if (!root.sameDevices(root.devices, list))
            root.devices = list
    }

    function findDevice(address) {
        var current = Bluetooth.defaultAdapter
        if (!current)
            return null
        var values = current.devices.values
        for (var i = 0; i < values.length; i++) {
            if (values[i].address === address)
                return values[i]
        }
        return null
    }

    function setEnabled(value) {
        var current = Bluetooth.defaultAdapter
        if (!current)
            return
        current.enabled = value
        root.error = ""
        if (!value) {
            enableScanTimer.stop()
            root.stopScan()
            root.devices = []
            root.pendingConnect = ""
        } else {
            Qt.callLater(root.refreshDevices)
            enableScanTimer.restart()
        }
    }

    function startScan() {
        var current = Bluetooth.defaultAdapter
        if (!current || !current.enabled || root.scanning)
            return
        root.error = ""
        root.scanning = true
        current.discovering = true
        scanTimer.restart()
    }

    function stopScan() {
        var current = Bluetooth.defaultAdapter
        if (current && current.discovering)
            current.discovering = false
        root.scanning = false
        scanTimer.stop()
        root.refreshDevices()
    }

    function toggleDevice(device) {
        if (!device)
            return
        root.error = ""
        if (device.connected) {
            device.disconnect()
            return
        }
        if (device.paired) {
            device.connect()
            return
        }
        root.pendingConnect = device.address
        pairDeadline.restart()
        device.pair()
    }

    function forgetDevice(device) {
        if (!device)
            return
        root.error = ""
        if (device.connected) {
            root.pendingForget = device.address
            device.disconnect()
            forgetTimer.restart()
            return
        }
        device.forget()
        root.refreshDevices()
    }

    function deviceSubtitle(device) {
        if (device.connected) {
            if (device.battery >= 0) {
                var pct = device.battery <= 1
                    ? Math.round(device.battery * 100)
                    : Math.round(device.battery)
                return "Connected · " + pct + "%"
            }
            return "Connected"
        }
        if (device.pairing)
            return "Pairing…"
        if (device.paired)
            return "Paired"
        return "Available"
    }

    onVisibleChanged: {
        if (visible) {
            root.refreshDevices()
            if (root.enabled)
                Qt.callLater(root.startScan)
        } else {
            enableScanTimer.stop()
            root.stopScan()
            root.pendingConnect = ""
            root.error = ""
        }
    }

    Timer {
        id: scanTimer
        interval: 8000
        repeat: false
        onTriggered: root.stopScan()
    }

    Timer {
        id: enableScanTimer
        interval: 1200
        repeat: false
        onTriggered: {
            root.refreshDevices()
            if (root.enabled)
                root.startScan()
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.visible
        onTriggered: root.refreshDevices()
    }

    Timer {
        id: pairDeadline
        interval: 15000
        repeat: false
        onTriggered: {
            if (root.pendingConnect !== "") {
                root.error = "Could not pair with the device"
                root.pendingConnect = ""
            }
        }
    }

    Timer {
        id: forgetTimer
        interval: 550
        repeat: false
        onTriggered: {
            var device = root.findDevice(root.pendingForget)
            if (device)
                device.forget()
            root.pendingForget = ""
            root.refreshDevices()
        }
    }

    Timer {
        interval: 500
        repeat: true
        running: root.pendingConnect !== ""
        onTriggered: {
            var device = root.findDevice(root.pendingConnect)
            if (!device)
                return
            if (device.paired) {
                device.connect()
                root.pendingConnect = ""
                pairDeadline.stop()
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.surfaceFillFor(Theme.glassAccentBluetooth)
        border.width: Theme.containerBorderWidth
        border.color: Theme.surfaceContainerBorderFor(Theme.glassAccentBluetooth)

        SurfaceHighlight { cornerRadius: parent.radius }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        NetworkCard {

            accent: Theme.glassAccentBluetooth
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            visible: root.error !== ""
            danger: true

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 8

                SvgIcon {
                    source: root.iconsPath + "no-bluetooth.svg"
                    size: 14
                    tint: Theme.softError
                }

                AppText {
                    Layout.fillWidth: true
                    text: root.error
                    color: Theme.softError
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }

                NetworkActionButton {
                    label: "Dismiss"
                    onClicked: root.error = ""
                }
            }
        }

        NetworkCard {

            accent: Theme.glassAccentBluetooth
            Layout.fillWidth: true
            Layout.preferredHeight: 70

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                NetworkIconBadge {
                    icon: root.enabled
                        ? root.iconsPath + "bluetooth.svg"
                        : root.iconsPath + "no-bluetooth.svg"
                    accent: root.enabled ? Theme.glassAccentBluetooth : Theme.inkSurfVar
                    size: 38
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    AppText {
                        text: "Bluetooth"
                        color: Theme.inkSurf
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    AppText {
                        Layout.fillWidth: true
                        text: !root.adapter
                            ? "No Bluetooth adapter"
                            : root.enabled
                                ? "On · " + root.devices.length
                                    + (root.devices.length === 1 ? " device" : " devices")
                                : "Off"
                        color: root.enabled ? Theme.softSecondary : Theme.inkSurfVar
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }

                    AppText {
                        Layout.fillWidth: true
                        text: root.adapter ? "Adapter " + root.adapterName : "Hardware not available"
                        color: Theme.inkSurfVar
                        opacity: 0.70
                        font.pixelSize: 9
                        elide: Text.ElideRight
                    }
                }

                SettingToggle {
                    Layout.alignment: Qt.AlignVCenter
                    checked: root.enabled
                    enabled: root.adapter !== null
                    onToggled: root.setEnabled(!root.enabled)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            AppText {
                text: "Devices"
                color: Theme.inkSurf
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }

            AppText {
                text: root.devices.length > 0 ? String(root.devices.length) : ""
                color: Theme.inkSurfVar
                opacity: 0.7
                font.pixelSize: 9
            }

            Item { Layout.fillWidth: true }

            NetworkActionButton {
                label: root.scanning ? "Scanning…" : "Scan"
                icon: root.iconsPath + "refresh.svg"
                accent: true
                enabled: root.enabled && !root.scanning
                onClicked: root.startScan()
            }
        }

        NetworkCard {

            accent: Theme.glassAccentBluetooth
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
                        color: Theme.alpha(Theme.glassAccentBluetooth, 0.45)
                    }

                    background: Item { }
                }

                Column {
                    id: deviceColumn
                    width: scroll.availableWidth
                    spacing: 2

                    Repeater {
                        model: root.enabled ? root.devices : []

                        Rectangle {
                            id: deviceRow
                            required property var modelData

                            width: deviceColumn.width
                            height: 56
                            radius: 9
                            color: modelData.connected
                                ? Theme.surfaceActiveFill(Theme.glassAccentBluetooth)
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
                                    icon: root.iconsPath + "bluetooth.svg"
                                    accent: modelData.connected ? Theme.glassAccentBluetooth : Theme.inkSurfVar
                                    size: 30
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    AppText {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        color: modelData.connected ? Theme.softSecondary : Theme.inkSurf
                                        font.pixelSize: 11
                                        font.weight: modelData.connected ? Font.DemiBold : Font.Medium
                                        elide: Text.ElideRight
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        AppText {
                                            text: root.deviceSubtitle(modelData)
                                            color: modelData.connected ? Theme.glassAccentBluetooth : Theme.inkSurfVar
                                            opacity: modelData.connected ? 0.9 : 0.65
                                            font.pixelSize: 9
                                        }

                                        AppText {
                                            text: modelData.address
                                            color: Theme.inkSurfVar
                                            opacity: 0.45
                                            font.pixelSize: 9
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                NetworkActionButton {
                                    visible: modelData.connected
                                    label: "Disconnect"
                                    danger: true
                                    onClicked: root.toggleDevice(modelData)
                                }

                                NetworkActionButton {
                                    visible: !modelData.connected && modelData.paired
                                    label: "Connect"
                                    accent: true
                                    onClicked: root.toggleDevice(modelData)
                                }

                                NetworkActionButton {
                                    visible: modelData.paired
                                    icon: root.iconsPath + "trash.svg"
                                    iconOnly: true
                                    danger: true
                                    onClicked: root.forgetDevice(modelData)
                                }

                                NetworkActionButton {
                                    visible: !modelData.connected && !modelData.paired
                                    label: root.pendingConnect === modelData.address ? "Pairing…" : "Pair"
                                    accent: true
                                    enabled: root.pendingConnect !== modelData.address
                                    onClicked: root.toggleDevice(modelData)
                                }
                            }
                        }
                    }

                    Column {
                        width: deviceColumn.width
                        height: 132
                        visible: root.devices.length === 0 || !root.enabled
                        spacing: 8
                        topPadding: 28

                        SvgIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            source: root.enabled
                                ? root.iconsPath + "bluetooth.svg"
                                : root.iconsPath + "no-bluetooth.svg"
                            size: 26
                            tint: Theme.inkSurfVar
                            opacity: 0.65
                        }

                        AppText {
                            width: parent.width
                            text: !root.enabled
                                ? "Bluetooth is off. Turn it on to see nearby devices."
                                : root.scanning
                                    ? "Looking for nearby devices…"
                                    : "No devices found. Press Scan to search again."
                            color: Theme.inkSurfVar
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            font.pixelSize: 10
                            opacity: 0.75
                        }
                    }
                }
            }
        }
    }
}

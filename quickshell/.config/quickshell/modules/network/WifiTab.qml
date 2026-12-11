import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../core"
import "../../services"
import "../../components"
import "."

// Wi-Fi tab: radio state, Ethernet, nearby networks and their live traffic.
Item {
    id: root

    property string iconsPath: AppPaths.iconsDir
    property var passwordNetwork: null
    property string passwordText: ""
    property string passwordError: ""
    property bool _ratesActive: false

    readonly property bool wifiEnabled: NetworkBackend.wifiEnabled
    readonly property bool initialLoading: NetworkBackend.loading && !NetworkBackend.hasScanned
    readonly property var networks: NetworkBackend.networks
    readonly property var ethernet: NetworkBackend.ethernetInterfaces

    function formatSpeed(bps) {
        var value = Number(bps ?? 0)
        if (!isFinite(value) || value < 1)
            return "0 B/s"
        if (value < 1024)
            return Math.round(value) + " B/s"
        if (value < 1048576)
            return (value / 1024).toFixed(1) + " KB/s"
        return (value / 1048576).toFixed(1) + " MB/s"
    }

    function formatLink(mbps) {
        var value = Number(mbps ?? 0)
        if (!isFinite(value) || value <= 0)
            return ""
        if (value >= 1000) {
            var gbps = value / 1000
            return (gbps % 1 === 0 ? gbps.toFixed(0) : gbps.toFixed(1)) + " Gbps"
        }
        return value + " Mbps"
    }

    function isConnected(state) {
        return String(state ?? "").indexOf("connected") >= 0
    }

    function signalIcon(signal) {
        if (!root.wifiEnabled)
            return root.iconsPath + "no-wifi.svg"
        if (signal > 65)
            return root.iconsPath + "wifi-full1.svg"
        if (signal > 35)
            return root.iconsPath + "wifi-medium2.svg"
        return root.iconsPath + "wifi-low1.svg"
    }

    function statusText() {
        if (root.initialLoading)
            return "Reading network state…"
        if (!root.wifiEnabled)
            return "Radio off"
        if (NetworkBackend.activeSsid !== "")
            return "Connected · " + NetworkBackend.activeSsid
        if (NetworkBackend.wifiState !== "")
            return "Disconnected"
        return "No Wi-Fi device"
    }

    function interfaceText() {
        if (root.initialLoading)
            return "Detecting wireless interface…"
        if (NetworkBackend.wifiInterface === "")
            return "No wireless interface"
        return "Interface " + NetworkBackend.wifiInterface
            + (NetworkBackend.wifiIp !== "" ? " · " + NetworkBackend.wifiIp : "")
    }

    function securityText(network) {
        return network && network.security !== "" ? network.security : "Open network"
    }

    function networkSubtitle(network) {
        if (network.active)
            return "Connected"
        if (network.saved)
            return "Saved · " + root.securityText(network)
        return root.securityText(network)
    }

    function requestConnect(network) {
        if (!network || network.active || NetworkBackend.busy)
            return
        NetworkBackend.clearError()
        if (network.security !== "" && !network.saved) {
            root.passwordNetwork = network
            return
        }
        NetworkBackend.connectNetwork(network, "")
    }

    function cancelPassword() {
        root.passwordNetwork = null
        root.passwordText = ""
        root.passwordError = ""
    }

    function submitPassword() {
        if (!root.passwordNetwork)
            return
        if (root.passwordText === "") {
            root.passwordError = "Enter the network password"
            return
        }
        var network = root.passwordNetwork
        var password = root.passwordText
        root.cancelPassword()
        NetworkBackend.connectNetwork(network, password)
    }

    onPasswordNetworkChanged: {
        if (root.passwordNetwork) {
            root.passwordText = ""
            root.passwordError = ""
            Qt.callLater(function () { passwordField.forceActiveFocus() })
        }
    }

    function syncRates() {
        if (root.visible && !root._ratesActive) {
            root._ratesActive = true
            NetworkBackend.setRatesActive(true)
        } else if (!root.visible && root._ratesActive) {
            root._ratesActive = false
            NetworkBackend.setRatesActive(false)
        }
    }

    onVisibleChanged: {
        root.syncRates()
        if (visible) {
            NetworkBackend.refresh()
            NetworkBackend.clearError()
            Qt.callLater(function () { networkFlick.contentY = 0 })
        } else {
            root.cancelPassword()
        }
    }

    Component.onCompleted: root.syncRates()

    Component.onDestruction: {
        if (root._ratesActive)
            NetworkBackend.setRatesActive(false)
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.surfaceFillFor(Theme.glassAccentWifi)
        border.width: Theme.containerBorderWidth
        border.color: Theme.surfaceContainerBorderFor(Theme.glassAccentWifi)

        SurfaceHighlight { cornerRadius: parent.radius }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        NetworkCard {

            accent: Theme.glassAccentWifi
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            visible: NetworkBackend.error !== ""
            danger: true

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 8

                SvgIcon {
                    source: root.iconsPath + "no-wifi.svg"
                    size: 14
                    tint: Theme.softError
                }

                AppText {
                    Layout.fillWidth: true
                    text: NetworkBackend.error
                    color: Theme.softError
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }

                NetworkActionButton {
                    label: "Dismiss"
                    onClicked: NetworkBackend.clearError()
                }
            }
        }

        NetworkCard {

            accent: Theme.glassAccentWifi
            Layout.fillWidth: true
            Layout.preferredHeight: 70

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                NetworkIconBadge {
                    icon: root.wifiEnabled
                        ? root.iconsPath + "wifi-full1.svg"
                        : root.iconsPath + (root.initialLoading ? "wifi-none.svg" : "no-wifi.svg")
                    accent: root.wifiEnabled ? Theme.primary : Theme.inkSurfVar
                    size: 38
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    AppText {
                        text: "Wi-Fi"
                        color: Theme.inkSurf
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }

                    AppText {
                        Layout.fillWidth: true
                        text: root.statusText()
                        color: root.wifiEnabled ? Theme.softPrimary : Theme.inkSurfVar
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }

                    AppText {
                        Layout.fillWidth: true
                        text: root.interfaceText()
                        color: Theme.inkSurfVar
                        opacity: 0.70
                        font.pixelSize: 9
                        elide: Text.ElideRight
                    }
                }

                SettingToggle {
                    Layout.alignment: Qt.AlignVCenter
                    checked: root.wifiEnabled
                    enabled: !NetworkBackend.actionRunning && !root.initialLoading
                    onToggled: NetworkBackend.setWifiEnabled(!root.wifiEnabled)
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                SvgIcon {
                    source: root.iconsPath + "ethernet.svg"
                    size: 12
                    tint: Theme.softSecondary
                }

                AppText {
                    text: "Ethernet"
                    color: Theme.inkSurf
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }

                Item { Layout.fillWidth: true }

                AppText {
                    text: root.ethernet.length === 0
                        ? "No interface"
                        : root.ethernet.length + (root.ethernet.length === 1 ? " interface" : " interfaces")
                    color: Theme.inkSurfVar
                    opacity: 0.7
                    font.pixelSize: 9
                }
            }

            NetworkCard {

                accent: Theme.glassAccentWifi
                Layout.fillWidth: true
                Layout.preferredHeight: 50
                visible: root.ethernet.length === 0

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    NetworkIconBadge {
                        icon: root.iconsPath + "ethernet.svg"
                        accent: Theme.inkSurfVar
                        size: 28
                    }

                    AppText {
                        Layout.fillWidth: true
                        text: "No Ethernet interface detected"
                        color: Theme.inkSurfVar
                        font.pixelSize: 10
                    }
                }
            }

            Repeater {
                model: root.ethernet

                NetworkCard {

                    accent: Theme.glassAccentWifi
                    required property var modelData

                    readonly property bool connected: root.isConnected(modelData.state)
                    readonly property var rate: NetworkBackend.rates[modelData.name] ?? ({ rx: 0, tx: 0 })

                    Layout.fillWidth: true
                    Layout.preferredHeight: 62

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 10

                        NetworkIconBadge {
                            icon: root.iconsPath + "ethernet.svg"
                            accent: connected ? Theme.primary : Theme.inkSurfVar
                            size: 30
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                AppText {
                                    text: modelData.name
                                    color: connected ? Theme.softPrimary : Theme.inkSurf
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }

                                AppText {
                                    text: connected ? "Connected" : modelData.state
                                    color: connected ? Theme.primary : Theme.inkSurfVar
                                    font.pixelSize: 9
                                }
                            }

                            AppText {
                                Layout.fillWidth: true
                                text: [
                                    modelData.connection,
                                    modelData.ip,
                                    root.formatLink(modelData.speed) !== ""
                                        ? root.formatLink(modelData.speed) + " link"
                                        : ""
                                ].filter(function (part) { return part !== "" }).join(" · ")
                                color: Theme.inkSurfVar
                                opacity: 0.75
                                font.pixelSize: 9
                                elide: Text.ElideRight
                            }

                            Row {
                                visible: connected
                                spacing: 8

                                Row {
                                    spacing: 3
                                    SvgIcon {
                                        source: root.iconsPath + "receive.svg"
                                        size: 9
                                        tint: Theme.softPrimary
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    AppText {
                                        text: root.formatSpeed(rate.rx)
                                        color: Theme.softPrimary
                                        font.pixelSize: 9
                                    }
                                }

                                Row {
                                    spacing: 3
                                    SvgIcon {
                                        source: root.iconsPath + "transmit.svg"
                                        size: 9
                                        tint: Theme.softSecondary
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    AppText {
                                        text: root.formatSpeed(rate.tx)
                                        color: Theme.softSecondary
                                        font.pixelSize: 9
                                    }
                                }
                            }
                        }

                        NetworkActionButton {
                            label: connected ? "Disconnect" : "Connect"
                            accent: !connected
                            danger: connected
                            enabled: !NetworkBackend.busy
                            onClicked: {
                                if (connected)
                                    NetworkBackend.disconnectEthernet(modelData.name)
                                else
                                    NetworkBackend.connectEthernet(modelData.name)
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            AppText {
                text: "Wi-Fi networks"
                color: Theme.inkSurf
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }

            AppText {
                text: root.wifiEnabled && root.networks.length > 0
                    ? String(root.networks.length) : ""
                color: Theme.inkSurfVar
                opacity: 0.7
                font.pixelSize: 9
            }

            Item { Layout.fillWidth: true }

            NetworkActionButton {
                label: root.initialLoading
                    ? "Loading…"
                    : NetworkBackend.scanning ? "Scanning…" : "Refresh"
                icon: root.iconsPath + "refresh.svg"
                accent: true
                enabled: !NetworkBackend.busy && root.wifiEnabled && !root.initialLoading
                onClicked: NetworkBackend.rescan()
            }
        }

        NetworkCard {

            accent: Theme.glassAccentWifi
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Flickable {
                id: networkFlick
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                contentWidth: width
                contentHeight: networkColumn.height
                boundsBehavior: Flickable.StopAtBounds

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 3

                    contentItem: Rectangle {
                        implicitWidth: 3
                        radius: 2
                        color: Theme.alpha(Theme.primary, 0.45)
                    }

                    background: Item { }
                }

                Column {
                    id: networkColumn
                    width: networkFlick.width
                    spacing: 2

                    Repeater {
                        model: root.wifiEnabled ? root.networks : []

                        Rectangle {
                            id: networkRow
                            required property var modelData

                            readonly property var rate: NetworkBackend.rates[modelData.iface ?? ""] ?? ({ rx: 0, tx: 0 })
                            readonly property bool secure: modelData.security !== ""
                            readonly property bool showPasswordAction: secure && !modelData.saved && !modelData.active

                            width: networkColumn.width
                            height: 56
                            radius: 9
                            color: modelData.active
                                ? Theme.surfaceActiveFill(Theme.primary)
                                : (rowMa.containsMouse ? Theme.hoverLayer() : "transparent")
                            Behavior on color { ColorAnimation { duration: 120 } }

                            MouseArea {
                                id: rowMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: modelData.active ? Qt.ArrowCursor : Qt.PointingHandCursor
                                onClicked: root.requestConnect(modelData)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 6
                                spacing: 9

                                SvgIcon {
                                    source: root.signalIcon(modelData.signal)
                                    size: 16
                                    tint: modelData.active ? Theme.primary : Theme.inkSurfVar
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    AppText {
                                        Layout.fillWidth: true
                                        text: modelData.ssid
                                        color: modelData.active ? Theme.softPrimary : Theme.inkSurf
                                        font.pixelSize: 11
                                        font.weight: modelData.active ? Font.DemiBold : Font.Medium
                                        elide: Text.ElideRight
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 5

                                        AppText {
                                            text: root.networkSubtitle(modelData)
                                            color: modelData.active ? Theme.primary : Theme.inkSurfVar
                                            opacity: modelData.active ? 0.9 : 0.65
                                            font.pixelSize: 9
                                            elide: Text.ElideRight
                                        }

                                        SvgIcon {
                                            visible: networkRow.secure && !modelData.active
                                            source: root.iconsPath + "lock.svg"
                                            size: 9
                                            tint: Theme.inkSurfVar
                                            opacity: 0.55
                                        }
                                    }
                                }

                                Column {
                                    Layout.alignment: Qt.AlignVCenter
                                    visible: modelData.active
                                    spacing: 1

                                    Row {
                                        spacing: 3
                                        SvgIcon {
                                            source: root.iconsPath + "receive.svg"
                                            size: 9
                                            tint: Theme.softPrimary
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                        AppText {
                                            width: 46
                                            text: root.formatSpeed(networkRow.rate.rx)
                                            color: Theme.softPrimary
                                            font.pixelSize: 9
                                        }
                                    }

                                    Row {
                                        spacing: 3
                                        SvgIcon {
                                            source: root.iconsPath + "transmit.svg"
                                            size: 9
                                            tint: Theme.softSecondary
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                        AppText {
                                            width: 46
                                            text: root.formatSpeed(networkRow.rate.tx)
                                            color: Theme.softSecondary
                                            font.pixelSize: 9
                                        }
                                    }
                                }

                                NetworkActionButton {
                                    visible: modelData.active
                                    label: "Disconnect"
                                    danger: true
                                    enabled: !NetworkBackend.busy
                                    onClicked: NetworkBackend.disconnectWifi()
                                }

                                NetworkActionButton {
                                    visible: !modelData.active && modelData.saved
                                    label: "Connect"
                                    accent: true
                                    enabled: !NetworkBackend.busy
                                    onClicked: root.requestConnect(modelData)
                                }

                                NetworkActionButton {
                                    visible: modelData.saved
                                    icon: root.iconsPath + "trash.svg"
                                    iconOnly: true
                                    danger: true
                                    enabled: !NetworkBackend.busy
                                    onClicked: NetworkBackend.forgetNetwork(modelData.ssid)
                                }

                                NetworkActionButton {
                                    visible: !modelData.active && !modelData.saved
                                    label: networkRow.showPasswordAction ? "Connect" : "Join"
                                    accent: true
                                    enabled: !NetworkBackend.busy
                                    onClicked: root.requestConnect(modelData)
                                }
                            }
                        }
                    }

                    Column {
                        width: networkColumn.width
                        height: 132
                        visible: root.networks.length === 0 || !root.wifiEnabled
                        spacing: 8
                        topPadding: 28

                        SvgIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            source: root.initialLoading || root.wifiEnabled
                                ? root.iconsPath + "wifi-none.svg"
                                : root.iconsPath + "no-wifi.svg"
                            size: 26
                            tint: Theme.inkSurfVar
                            opacity: 0.65
                        }

                        AppText {
                            width: parent.width
                            text: root.initialLoading
                                ? "Reading the network state…"
                                : root.wifiEnabled
                                    ? "No networks found. Press Refresh to scan."
                                    : "Wi-Fi is off. Turn it on to see nearby networks."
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

    // Inline password prompt. A normal Qt Popup would create a separate window
    // and break the MorphMenu surface, so it lives inside the tab.
    Item {
        id: passwordOverlay
        anchors.fill: parent
        visible: root.passwordNetwork !== null
        z: 20

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: Qt.rgba(0, 0, 0, Theme.isLight ? 0.20 : 0.42)
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.cancelPassword()
        }

        Rectangle {
            width: Math.min(parent.width - 40, 340)
            height: 184
            anchors.centerIn: parent
            radius: 16
            color: Theme.glassMode ? Theme.surfaceOverlay(Theme.surfaceVariant, 0.98) : Theme.surfaceContainerHighest
            border.width: Theme.containerBorderWidth
            border.color: Theme.glassMode ? Theme.surfaceOverlay(Theme.primary, 0.22) : Theme.outlineVariant

            MouseArea { anchors.fill: parent; onClicked: {} }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 9

                    NetworkIconBadge {
                        icon: root.iconsPath + "lock.svg"
                        size: 30
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        AppText {
                            Layout.fillWidth: true
                            text: "Connect to " + (root.passwordNetwork ? root.passwordNetwork.ssid : "")
                            color: Theme.inkSurf
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        AppText {
                            text: "This network requires a password"
                            color: Theme.inkSurfVar
                            font.pixelSize: 9
                        }
                    }
                }

                TextField {
                    id: passwordField
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    placeholderText: "Password"
                    placeholderTextColor: Theme.alpha(Theme.inkSurfVar, 0.55)
                    echoMode: TextInput.Password
                    selectByMouse: true
                    color: Theme.inkSurf
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    leftPadding: 12
                    rightPadding: 12
                    onAccepted: root.submitPassword()

                    background: Rectangle {
                        radius: 10
                        color: Theme.surfaceHoverFor(Theme.glassAccentWifi)
                        border.width: Theme.surfaceBorderWidth
                        border.color: root.passwordError !== ""
                            ? Theme.alpha(Theme.err, 0.65)
                            : Theme.alpha(Theme.outlineVariant, 0.75)
                    }
                }

                AppText {
                    Layout.fillWidth: true
                    visible: root.passwordError !== ""
                    text: root.passwordError
                    color: Theme.softError
                    font.pixelSize: 9
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Item { Layout.fillWidth: true }

                    NetworkActionButton {
                        label: "Cancel"
                        onClicked: root.cancelPassword()
                    }

                    NetworkActionButton {
                        label: "Connect"
                        accent: true
                        enabled: !NetworkBackend.busy
                        onClicked: root.submitPassword()
                    }
                }
            }
        }
    }
}

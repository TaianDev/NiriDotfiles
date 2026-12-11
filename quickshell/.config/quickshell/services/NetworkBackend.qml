pragma Singleton

import QtQuick
import Quickshell.Io

// NetworkBackend — Wi-Fi, Ethernet and interface state via NetworkManager.
// Read-only scans are separate from actions; actions refresh shortly after they
// finish. No shell interpolation of SSIDs/passwords: they are passed as argv.
Item {
    id: root
    visible: false

    signal updated()

    property bool loading: false
    property bool scanning: false
    property bool actionRunning: false
    property bool hasScanned: false
    property string error: ""

    property bool wifiEnabled: false
    property string wifiInterface: ""
    property string wifiState: ""
    property string activeSsid: ""
    property string wifiIp: ""

    property var networks: []
    property var ethernetInterfaces: []
    property var interfaceAddresses: ({})

    // Per-interface traffic, refreshed only while some Wi-Fi tab is visible.
    // A small client counter avoids races when two bars crossfade.
    property int ratesClients: 0
    readonly property bool ratesEnabled: root.ratesClients > 0
    property var rates: ({})

    readonly property bool busy: root.loading || root.scanning || root.actionRunning

    property bool _pendingRefresh: false
    property string _actionError: ""
    property var _lastNetSamples: ({})
    property real _lastRateMs: 0

    function unescapeNmcli(text) {
        return String(text ?? "").replace(/\\:/g, ":").replace(/\\\\/g, "\\")
    }

    function splitNmcli(line) {
        var out = []
        var cur = ""
        var escaped = false
        for (var i = 0; i < line.length; i++) {
            var ch = line.charAt(i)
            if (escaped) {
                cur += ch
                escaped = false
            } else if (ch === "\\") {
                escaped = true
            } else if (ch === ":") {
                out.push(cur)
                cur = ""
            } else {
                cur += ch
            }
        }
        out.push(cur)
        return out
    }

    function section(text, start, end) {
        var a = text.indexOf(start)
        if (a < 0)
            return ""
        a += start.length
        var b = end !== "" ? text.indexOf(end, a) : text.length
        if (b < 0)
            b = text.length
        return text.substring(a, b).trim()
    }

    function parseDevices(text) {
        var devices = []
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()
            if (line === "")
                continue
            var parts = root.splitNmcli(line)
            if (parts.length < 4)
                continue
            devices.push({
                name: root.unescapeNmcli(parts[0]),
                type: parts[1],
                state: parts[2],
                connection: root.unescapeNmcli(parts.slice(3).join(":"))
            })
        }
        return devices
    }

    function parseSaved(text) {
        var saved = []
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()
            if (line === "")
                continue
            var cut = line.lastIndexOf(":")
            if (cut < 0)
                continue
            var name = root.unescapeNmcli(line.substring(0, cut))
            var type = line.substring(cut + 1)
            if (type === "802-11-wireless" || type === "wireguard" || type === "vpn")
                saved.push({ name: name, type: type })
        }
        return saved
    }

    function parseWifi(text) {
        var list = []
        var bySsid = ({})
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i]
            if (line.trim() === "")
                continue
            var first = line.indexOf(":")
            if (first < 0)
                continue
            var inUse = line.substring(0, first)
            var rest = line.substring(first + 1)
            var last = rest.lastIndexOf(":")
            if (last < 0)
                continue
            var signal = parseInt(rest.substring(last + 1), 10)
            var rest2 = rest.substring(0, last)
            var secColon = rest2.lastIndexOf(":")
            if (secColon < 0)
                continue
            var security = rest2.substring(secColon + 1)
            var ssid = root.unescapeNmcli(rest2.substring(0, secColon))
            if (ssid === "")
                continue

            var entry = {
                ssid: ssid,
                security: security === "--" ? "" : security,
                active: inUse === "*",
                signal: isNaN(signal) ? 0 : Math.max(0, Math.min(100, signal)),
                saved: false
            }

            var existing = bySsid[ssid]
            if (!existing || entry.active || entry.signal > existing.signal)
                bySsid[ssid] = entry
        }
        for (var ssid in bySsid)
            list.push(bySsid[ssid])
        return list
    }

    function parseAddr(text, devices) {
        var map = ({})
        if (text.trim() === "")
            return map
        try {
            var data = JSON.parse(text)
            for (var i = 0; i < data.length; i++) {
                var item = data[i]
                var ip = ""
                var info = item.addr_info ?? []
                for (var j = 0; j < info.length; j++) {
                    if (info[j].family === "inet") {
                        ip = info[j].local ?? ""
                        break
                    }
                }
                if (ip === "") {
                    for (var k = 0; k < info.length; k++) {
                        if (info[k].family === "inet6" && String(info[k].local).indexOf("fe80") !== 0) {
                            ip = info[k].local ?? ""
                            break
                        }
                    }
                }
                map[item.ifname] = {
                    ip: ip,
                    operstate: item.operstate ?? ""
                }
            }
        } catch (e) {
            // Keep partial state; the next refresh will retry.
        }
        return map
    }

    function parseSpeeds(text) {
        var map = ({})
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()
            if (line === "")
                continue
            var cut = line.indexOf(":")
            if (cut < 0)
                continue
            var speed = parseInt(line.substring(cut + 1), 10)
            if (!isNaN(speed))
                map[line.substring(0, cut)] = speed
        }
        return map
    }

    function parseNetDev(text) {
        var map = ({})
        var lines = text.split("\n")
        for (var i = 2; i < lines.length; i++) {
            var line = lines[i]
            var cut = line.indexOf(":")
            if (cut < 0)
                continue
            var name = line.substring(0, cut).trim()
            var values = line.substring(cut + 1).trim().split(/\s+/)
            if (name === "" || values.length < 9)
                continue
            var rx = parseFloat(values[0])
            var tx = parseFloat(values[8])
            if (!isNaN(rx) && !isNaN(tx))
                map[name] = { rx: rx, tx: tx }
        }
        return map
    }

    function sampleRates() {
        netFile.reload()
        var now = Date.now()
        var samples = root.parseNetDev(netFile.text())
        if (root._lastRateMs > 0 && now > root._lastRateMs) {
            var seconds = (now - root._lastRateMs) / 1000
            var nextRates = ({})
            for (var name in samples) {
                var prev = root._lastNetSamples[name]
                if (!prev || seconds <= 0)
                    continue
                nextRates[name] = {
                    rx: Math.max(0, (samples[name].rx - prev.rx) / seconds),
                    tx: Math.max(0, (samples[name].tx - prev.tx) / seconds)
                }
            }
            root.rates = nextRates
        }
        root._lastNetSamples = samples
        root._lastRateMs = now
    }

    function rateFor(name) {
        return root.rates[String(name ?? "")] ?? ({ rx: 0, tx: 0 })
    }

    function clearError() {
        root.error = ""
    }

    function setRatesActive(active) {
        root.ratesClients = Math.max(0, root.ratesClients + (active ? 1 : -1))
    }

    function sameNetworks(a, b) {
        if (a.length !== b.length)
            return false
        for (var i = 0; i < a.length; i++) {
            if (a[i].ssid !== b[i].ssid ||
                a[i].security !== b[i].security ||
                a[i].active !== b[i].active ||
                a[i].signal !== b[i].signal ||
                a[i].saved !== b[i].saved ||
                a[i].iface !== b[i].iface)
                return false
        }
        return true
    }

    function sameEthernet(a, b) {
        if (a.length !== b.length)
            return false
        for (var i = 0; i < a.length; i++) {
            if (a[i].name !== b[i].name ||
                a[i].state !== b[i].state ||
                a[i].connection !== b[i].connection ||
                a[i].ip !== b[i].ip ||
                a[i].operstate !== b[i].operstate ||
                a[i].speed !== b[i].speed)
                return false
        }
        return true
    }

    function applyScan(text) {
        var radio = root.section(text, "@@RADIO@@", "@@DEVICES@@").toLowerCase()
        var devices = root.parseDevices(root.section(text, "@@DEVICES@@", "@@WIFI@@"))
        var wifiText = root.section(text, "@@WIFI@@", "@@SAVED@@")
        var saved = root.parseSaved(root.section(text, "@@SAVED@@", "@@ADDR@@"))
        var addrText = root.section(text, "@@ADDR@@", "@@SPEED@@")
        var speeds = root.parseSpeeds(root.section(text, "@@SPEED@@", ""))
        var addresses = root.parseAddr(addrText, devices)

        root.wifiEnabled = radio.indexOf("enabled") >= 0
        root.interfaceAddresses = addresses

        var wifi = null
        var ethernet = []
        for (var i = 0; i < devices.length; i++) {
            var dev = devices[i]
            if (dev.type === "wifi" && wifi === null)
                wifi = dev
            else if (dev.type === "ethernet") {
                var addr = addresses[dev.name] ?? ({})
                ethernet.push({
                    name: dev.name,
                    state: dev.state,
                    connection: dev.connection,
                    ip: addr.ip ?? "",
                    operstate: addr.operstate ?? "",
                    speed: speeds[dev.name] ?? 0
                })
            }
        }

        root.wifiInterface = wifi ? wifi.name : ""
        root.wifiState = wifi ? wifi.state : ""
        root.activeSsid = (wifi && wifi.state.indexOf("connected") >= 0) ? wifi.connection : ""
        root.wifiIp = (wifi && addresses[wifi.name]) ? (addresses[wifi.name].ip ?? "") : ""

        var networkList = root.parseWifi(wifiText)
        var savedSet = ({})
        for (var s = 0; s < saved.length; s++)
            savedSet[saved[s].name] = true
        for (var n = 0; n < networkList.length; n++) {
            networkList[n].saved = savedSet[networkList[n].ssid] ?? false
            networkList[n].iface = root.wifiInterface
        }

        if (root.activeSsid !== "") {
            var found = false
            for (var a = 0; a < networkList.length; a++) {
                if (networkList[a].ssid === root.activeSsid) {
                    networkList[a].active = true
                    found = true
                }
            }
            if (!found) {
                networkList.unshift({
                    ssid: root.activeSsid,
                    security: "",
                    active: true,
                    signal: 100,
                    saved: true,
                    iface: root.wifiInterface
                })
            }
        }

        networkList.sort(function (a, b) {
            if (a.active !== b.active)
                return a.active ? -1 : 1
            return b.signal - a.signal
        })

        if (!root.sameNetworks(root.networks, networkList))
            root.networks = networkList
        if (!root.sameEthernet(root.ethernetInterfaces, ethernet))
            root.ethernetInterfaces = ethernet
        root.hasScanned = true
        root.updated()
    }

    function refresh() {
        if (scanProc.running) {
            root._pendingRefresh = true
            return
        }
        root.loading = true
        scanProc.running = false
        scanProc.running = true
    }

    function onScanFinished(text) {
        root.loading = false
        try {
            root.applyScan(text)
        } catch (e) {
            root.error = "Could not parse network state"
            console.warn("NetworkBackend: " + e)
        }
        if (root._pendingRefresh) {
            root._pendingRefresh = false
            Qt.callLater(root.refresh)
        }
    }

    function runAction(args, errorText) {
        if (root.actionRunning)
            return
        root._actionError = errorText ?? "Network action failed"
        root.actionRunning = true
        root.error = ""
        actionProc.args = args
        actionProc.running = false
        actionProc.running = true
    }

    function onActionFinished(code) {
        root.actionRunning = false
        if (code !== 0) {
            root.error = root._actionError
            return
        }
        actionRefreshTimer.restart()
    }

    function setWifiEnabled(enabled) {
        root.runAction(["nmcli", "radio", "wifi", enabled ? "on" : "off"],
                       enabled ? "Could not enable Wi-Fi" : "Could not disable Wi-Fi")
    }

    function rescan() {
        if (root.scanning)
            return
        root.scanning = true
        root.error = ""
        rescanProc.running = false
        rescanProc.running = true
    }

    function connectNetwork(network, password) {
        if (!network || network.active)
            return
        if (network.saved) {
            root.runAction(["nmcli", "connection", "up", "id", network.ssid],
                           "Could not connect to " + network.ssid)
            return
        }
        if (network.security !== "" && password !== undefined && String(password) !== "")
            root.runAction(["nmcli", "dev", "wifi", "connect", network.ssid,
                            "password", String(password)],
                           "Could not connect to " + network.ssid)
        else
            root.runAction(["nmcli", "dev", "wifi", "connect", network.ssid],
                           "Could not connect to " + network.ssid)
    }

    function disconnectWifi() {
        if (root.wifiInterface === "")
            return
        root.runAction(["nmcli", "device", "disconnect", root.wifiInterface],
                       "Could not disconnect Wi-Fi")
    }

    function forgetNetwork(ssid) {
        root.runAction(["nmcli", "connection", "delete", "id", ssid],
                       "Could not forget " + ssid)
    }

    function connectEthernet(iface) {
        root.runAction(["nmcli", "device", "connect", iface],
                       "Could not connect Ethernet")
    }

    function disconnectEthernet(iface) {
        root.runAction(["nmcli", "device", "disconnect", iface],
                       "Could not disconnect Ethernet")
    }

    Process {
        id: scanProc
        command: ["bash", "-c",
            "export LC_ALL=C; " +
            "printf '@@RADIO@@\\n'; nmcli radio wifi 2>/dev/null; " +
            "printf '@@DEVICES@@\\n'; nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status 2>/dev/null; " +
            "printf '@@WIFI@@\\n'; nmcli -t -f IN-USE,SSID,SECURITY,SIGNAL dev wifi list 2>/dev/null; " +
            "printf '@@SAVED@@\\n'; nmcli -t -f NAME,TYPE connection show 2>/dev/null; " +
            "printf '@@ADDR@@\\n'; ip -j addr show 2>/dev/null; " +
            "printf '\\n@@SPEED@@\\n'; " +
            "for i in /sys/class/net/*; do n=${i##*/}; s=$(cat \"$i/speed\" 2>/dev/null); " +
            "[ -n \"$s\" ] && printf '%s:%s\\n' \"$n\" \"$s\"; done; true"
        ]

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.onScanFinished(this.text)
        }

        onExited: (code) => {
            if (code !== 0 && root.loading) {
                root.loading = false
                root.error = "Could not read network state"
            }
        }
    }

    Process {
        id: actionProc
        property var args: ["true"]
        command: args
        onExited: (code) => root.onActionFinished(code)
    }

    Process {
        id: rescanProc
        command: ["nmcli", "dev", "wifi", "rescan"]
        onExited: (code) => {
            if (code !== 0)
                root.error = "Could not rescan Wi-Fi networks"
            rescanTimer.restart()
        }
    }

    Timer {
        id: rescanTimer
        interval: 900
        repeat: false
        onTriggered: {
            root.scanning = false
            root.refresh()
        }
    }

    Timer {
        id: actionRefreshTimer
        interval: 650
        repeat: false
        onTriggered: root.refresh()
    }

    FileView {
        id: netFile
        path: "/proc/net/dev"
        blockLoading: true
        watchChanges: false
    }

    Timer {
        interval: 1000
        running: root.ratesEnabled
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sampleRates()
    }

    onRatesEnabledChanged: {
        if (!root.ratesEnabled) {
            root.rates = ({})
            root._lastNetSamples = ({})
            root._lastRateMs = 0
        }
    }

    // Warm the first scan so opening the menu does not flash an empty state.
    Component.onCompleted: root.refresh()
}

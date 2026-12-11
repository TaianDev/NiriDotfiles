pragma Singleton

import QtQuick
import Quickshell.Io

// VpnBackend — WireGuard tunnels managed by NetworkManager.
// The UI never needs root: listing and up/down go through nmcli. Stats are
// best-effort over `wg show all dump` and are simply omitted when unavailable.
Item {
    id: root
    visible: false

    signal updated()

    property bool loading: false
    property bool actionRunning: false
    property string error: ""
    property var tunnels: []
    property string _actionError: ""

    readonly property bool busy: root.loading || root.actionRunning
    readonly property int activeCount: {
        var count = 0
        for (var i = 0; i < root.tunnels.length; i++) {
            if (root.tunnels[i].active)
                count++
        }
        return count
    }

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

    function parseTunnels(text) {
        var list = []
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()
            if (line === "")
                continue
            var parts = root.splitNmcli(line)
            if (parts.length < 3)
                continue
            var type = parts[1].trim()
            if (type !== "wireguard" && type !== "vpn")
                continue
            var device = root.unescapeNmcli(parts.slice(2).join(":"))
            if (device === "--")
                device = ""
            list.push({
                name: root.unescapeNmcli(parts[0]),
                type: type,
                device: device,
                active: device !== "",
                handshake: 0,
                rx: 0,
                tx: 0,
                endpoint: ""
            })
        }
        return list
    }

    function parseWg(text) {
        var stats = ({})
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var parts = lines[i].trim().split("\t")
            if (parts.length < 8)
                continue
            var iface = parts[0]
            var entry = stats[iface] ?? ({
                handshake: 0,
                rx: 0,
                tx: 0,
                endpoint: ""
            })
            var handshake = parseInt(parts[5], 10)
            var rx = parseInt(parts[6], 10)
            var tx = parseInt(parts[7], 10)
            if (!isNaN(handshake))
                entry.handshake = Math.max(entry.handshake, handshake)
            if (!isNaN(rx))
                entry.rx += rx
            if (!isNaN(tx))
                entry.tx += tx
            if (parts[3] !== "" && parts[3] !== "(none)")
                entry.endpoint = parts[3]
            stats[iface] = entry
        }
        return stats
    }

    function sameTunnels(a, b) {
        if (a.length !== b.length)
            return false
        for (var i = 0; i < a.length; i++) {
            if (a[i].name !== b[i].name ||
                a[i].type !== b[i].type ||
                a[i].device !== b[i].device ||
                a[i].active !== b[i].active ||
                a[i].handshake !== b[i].handshake ||
                a[i].rx !== b[i].rx ||
                a[i].tx !== b[i].tx ||
                a[i].endpoint !== b[i].endpoint)
                return false
        }
        return true
    }

    function applyScan(text) {
        var tunnels = root.parseTunnels(root.section(text, "@@CONNS@@", "@@WG@@"))
        var stats = root.parseWg(root.section(text, "@@WG@@", ""))
        for (var i = 0; i < tunnels.length; i++) {
            var stat = stats[tunnels[i].device] ?? null
            if (stat) {
                tunnels[i].handshake = stat.handshake
                tunnels[i].rx = stat.rx
                tunnels[i].tx = stat.tx
                tunnels[i].endpoint = stat.endpoint
            }
        }
        if (!root.sameTunnels(root.tunnels, tunnels))
            root.tunnels = tunnels
        root.updated()
    }

    function refresh() {
        if (scanProc.running)
            return
        root.loading = true
        scanProc.running = false
        scanProc.running = true
    }

    function clearError() {
        root.error = ""
    }

    function runAction(args, errorText) {
        if (root.actionRunning)
            return
        root._actionError = errorText ?? "VPN action failed"
        root.actionRunning = true
        root.error = ""
        actionProc.args = args
        actionProc.running = false
        actionProc.running = true
    }

    function connectTunnel(name) {
        root.runAction(["nmcli", "connection", "up", "id", name],
                       "Could not connect " + name)
    }

    function disconnectTunnel(name) {
        root.runAction(["nmcli", "connection", "down", "id", name],
                       "Could not disconnect " + name)
    }

    Process {
        id: scanProc
        command: ["bash", "-c",
            "export LC_ALL=C; " +
            "printf '@@CONNS@@\\n'; nmcli -t -f NAME,TYPE,DEVICE connection show 2>/dev/null; " +
            "printf '@@WG@@\\n'; wg show all dump 2>/dev/null; true"
        ]

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                root.loading = false
                try {
                    root.applyScan(this.text)
                } catch (e) {
                    root.error = "Could not parse VPN state"
                    console.warn("VpnBackend: " + e)
                }
            }
        }

        onExited: (code) => {
            if (code !== 0 && root.loading) {
                root.loading = false
                root.error = "Could not read VPN state"
            }
        }
    }

    Process {
        id: actionProc
        property var args: ["true"]
        command: args
        onExited: (code) => {
            root.actionRunning = false
            if (code !== 0) {
                root.error = root._actionError
                return
            }
            refreshTimer.restart()
        }
    }

    Timer {
        id: refreshTimer
        interval: 700
        repeat: false
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()
}

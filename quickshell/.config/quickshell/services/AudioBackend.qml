pragma Singleton

import QtQuick
import Quickshell.Io
import "../utils/AudioParser.js" as Parser

// AudioBackend — single source of truth for PipeWire cards, profiles, routes,
// sinks, sources and default devices.
//
// Reads `pw-dump` (rich JSON) and writes through `wpctl`, so it works with UCM
// cards (HiFi + routes), classic ACP profiles (output:/input:/duplex), Bluetooth
// and virtual devices. The UI only consumes the normalized `cards` and groups.
Item {
    id: root
    visible: false

    signal updated()

    property var state: ({
        version: 0,
        cards: [],
        outputs: [],
        inputs: [],
        profileOptions: [],
        defaults: {}
    })
    property bool loading: false
    property bool actionRunning: false
    property bool initialized: false
    property string error: ""

    readonly property var cards: root.state.cards ?? []
    readonly property var outputs: root.state.outputs ?? []
    readonly property var inputs: root.state.inputs ?? []
    readonly property var profileOptions: root.state.profileOptions ?? []
    readonly property var defaults: root.state.defaults ?? ({})

    readonly property bool busy: root.loading || root.actionRunning
    readonly property bool hasCards: root.cards.length > 0

    property bool _pendingRefresh: false
    property var _pendingAction: null
    property int _retry: 0

    function refresh() {
        if (dumpProc.running) {
            root._pendingRefresh = true
            return
        }
        root.loading = true
        root.error = ""
        dumpProc.running = false
        dumpProc.running = true
    }

    function handleDump(text) {
        try {
            var parsed = Parser.parseDump(JSON.parse(text))
            root.state = parsed
            root.initialized = true
            root.error = ""
            root.loading = false
            root.updated()
            root.afterRefresh()
        } catch (e) {
            root.loading = false
            root.error = "Could not parse audio state"
            console.warn("AudioBackend: " + e)
        }

        if (root._pendingRefresh) {
            root._pendingRefresh = false
            Qt.callLater(root.refresh)
        }
    }

    function select(option) {
        if (!option || root.busy)
            return
        if (option.active)
            return

        var plan = Parser.planSelection(root.state, option)
        if (plan.error) {
            root.error = plan.error
            return
        }
        if (!plan.setProfile && !plan.setDefault && !plan.thenDefaultBy)
            return

        root.error = ""
        root._pendingAction = plan
        root._retry = 0
        root.actionRunning = true
        root.runPlan(plan)
    }

    function runPlan(plan) {
        if (plan.setProfile && !root.isProfileActive(plan.setProfile.cardId,
                                                   plan.setProfile.index)) {
            root.runProfile(plan.setProfile)
        } else if (plan.setDefault) {
            root.runDefault(plan.setDefault.nodeId)
        } else if (plan.thenDefaultBy) {
            root.refresh()
        } else {
            root.finishAction()
        }
    }

    function isProfileActive(cardId, profileIndex) {
        for (var i = 0; i < root.cards.length; i++) {
            if (String(root.cards[i].id) === String(cardId))
                return root.cards[i].activeProfileIndex === profileIndex
        }
        return false
    }

    function runProfile(profile) {
        profileProc.args = [
            "wpctl", "set-profile",
            String(profile.cardId), String(profile.index)
        ]
        profileProc.running = false
        profileProc.running = true
    }

    function runDefault(nodeId) {
        defaultProc.args = ["wpctl", "set-default", String(nodeId)]
        defaultProc.running = false
        defaultProc.running = true
    }

    function onProfileExited(code) {
        if (code !== 0) {
            root.error = "Could not change audio profile"
            root.finishAction()
            return
        }
        refreshTimer.restart()
    }

    function onDefaultExited(code) {
        if (code !== 0) {
            root.error = "Could not change default device"
            root.finishAction()
            return
        }
        refreshTimer.restart()
    }

    function afterRefresh() {
        var plan = root._pendingAction
        if (!plan)
            return

        if (plan.thenDefaultBy && !plan._defaultStarted) {
            var node = Parser.findNodeForRoute(
                root.state,
                plan.thenDefaultBy.cardId,
                plan.thenDefaultBy.routeDevice,
                plan.thenDefaultBy.direction)

            if (node) {
                plan._defaultStarted = true
                root.runDefault(node.nodeId)
                return
            }

            if (root._retry < 2) {
                root._retry++
                refreshTimer.restart()
                return
            }

            root.error = "Could not find the output/input after changing the profile"
            root.finishAction()
            return
        }

        root.finishAction()
    }

    function finishAction() {
        root.actionRunning = false
        root._pendingAction = null
        root._retry = 0
    }

    Process {
        id: dumpProc
        command: ["pw-dump"]

        stdout: StdioCollector {
            onStreamFinished: root.handleDump(this.text)
        }

        onExited: (code) => {
            if (code !== 0 && root.loading) {
                root.loading = false
                root.error = "Could not read audio state (pw-dump)"
            }
        }
    }

    Process {
        id: profileProc
        property var args: ["true"]
        command: args
        onExited: (code) => root.onProfileExited(code)
    }

    Process {
        id: defaultProc
        property var args: ["true"]
        command: args
        onExited: (code) => root.onDefaultExited(code)
    }

    Timer {
        id: refreshTimer
        interval: 380
        repeat: false
        onTriggered: root.refresh()
    }

    IpcHandler {
        target: "audio"

        function refresh(): void { root.refresh() }

        function select(key: string): void {
            var all = []
            var i
            for (i = 0; i < root.outputs.length; i++)
                all.push(root.outputs[i])
            for (i = 0; i < root.inputs.length; i++)
                all.push(root.inputs[i])
            for (i = 0; i < root.profileOptions.length; i++)
                all.push(root.profileOptions[i])
            for (i = 0; i < all.length; i++) {
                if (all[i].key === key) {
                    root.select(all[i])
                    return
                }
            }
            root.error = "Audio option not found: " + key
        }
    }
}

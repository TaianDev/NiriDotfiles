pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root
    visible: false

    property bool panelOpen: false

    onPanelOpenChanged: {
        if (!root.panelOpen)
            PopupManager.notifyClosed(PopupManager.powerId)
    }

    Connections {
        target: PopupManager
        function onCloseRequested(id) {
            if (id === PopupManager.powerId)
                root.panelOpen = false
        }
    }

    function openPanel() {
        PopupManager.openExclusive(PopupManager.powerId)
        root.panelOpen = true
    }

    function closePanel() {
        root.panelOpen = false
    }

    function togglePanel() {
        if (root.panelOpen)
            root.closePanel()
        else
            root.openPanel()
    }

    function lock() {
        lockRunner.running = false
        lockRunner.running = true
    }

    function sleep() {
        suspendRunner.running = false
        suspendRunner.running = true
    }

    function logout() {
        logoutRunner.running = false
        logoutRunner.running = true
    }

    function poweroff() {
        poweroffRunner.running = false
        poweroffRunner.running = true
    }

    function reboot() {
        rebootRunner.running = false
        rebootRunner.running = true
    }

    function executeCommand(cmd) {
        cmdRunner.command = cmd
        cmdRunner.running = false
        cmdRunner.running = true
    }

    Process {
        id: lockRunner
        command: ["bash", Quickshell.env("HOME") + "/.config/quickshell/scripts/session-lock.sh"]
    }

    Process {
        id: suspendRunner
        command: ["systemctl", "suspend"]
    }

    Process {
        id: logoutRunner
        command: ["niri", "msg", "action", "quit", "--skip-confirmation"]
    }

    Process {
        id: poweroffRunner
        command: ["systemctl", "poweroff"]
    }

    Process {
        id: rebootRunner
        command: ["systemctl", "reboot"]
    }

    Process {
        id: cmdRunner
        command: ["true"]
    }

    IpcHandler {
        target: "power_menu"
        function toggle(): void { root.togglePanel() }
        function open(): void { root.openPanel() }
        function close(): void { root.closePanel() }
    }
}

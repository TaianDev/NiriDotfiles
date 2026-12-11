pragma Singleton

import QtQuick
import Quickshell.Io
import "../core"

// Caffeine: controla los timeouts de swayidle sin recurrir a IdleInhibitor.
//   off   → configuración normal de idle.conf
//   full  → sin bloqueo, sin suspensión y sin apagado de pantalla
//   lock  → se permite el bloqueo, pero no la suspensión ni el apagado
Item {
    id: root
    visible: false

    readonly property int off: 0
    readonly property int full: 1
    readonly property int lockOnly: 2

    property int mode: off
    property int lastMode: full
    property bool userChanged: false

    readonly property bool enabled: mode !== off
    readonly property bool fullMode: mode === full
    readonly property bool lockMode: mode === lockOnly

    readonly property string confDir: AppPaths.homeDir + "/.config/quickshell"
    readonly property string confPath: root.confDir + "/caffeine.conf"
    readonly property string idleScript: AppPaths.homeDir + "/.config/niri/scripts/idle.sh"

    readonly property string modeName: root.mode === root.full
        ? "full" : root.mode === root.lockOnly ? "lock" : "off"
    readonly property string lastModeName: root.lastMode === root.lockOnly
        ? "lock" : "full"

    function setMode(next) {
        const value = Number(next)
        if (value !== root.off && value !== root.full && value !== root.lockOnly)
            return
        if (value === root.mode)
            return

        root.userChanged = true
        root.mode = value
        if (value !== root.off)
            root.lastMode = value
        root.applyMode()
    }

    function toggle() {
        root.setMode(root.enabled ? root.off : root.lastMode)
    }

    function applyMode() {
        if (AppPaths.homeDir === "")
            return

        applyRunner.command = ["bash", "-c",
            "mkdir -p \"$1\" && " +
            "printf 'CAFFEINE_MODE=%s\\nCAFFEINE_LAST=%s\\n' \"$2\" \"$3\" > \"$1/caffeine.conf\" && " +
            "if [ -x \"$4\" ]; then pkill -x swayidle 2>/dev/null || true; " +
            "sleep 0.2; setsid -f \"$4\" >/dev/null 2>&1; fi",
            "caffeine",
            root.confDir,
            root.modeName,
            root.lastModeName,
            root.idleScript]
        applyRunner.running = false
        applyRunner.running = true
    }

    function restore(text) {
        if (!text || root.userChanged)
            return

        const lastMatch = /^CAFFEINE_LAST=(full|lock)$/m.exec(text)
        if (lastMatch)
            root.lastMode = lastMatch[1] === "lock" ? root.lockOnly : root.full

        const modeMatch = /^CAFFEINE_MODE=(off|full|lock)$/m.exec(text)
        if (!modeMatch)
            return

        root.mode = modeMatch[1] === "full" ? root.full
            : modeMatch[1] === "lock" ? root.lockOnly : root.off
        if (root.mode !== root.off)
            root.lastMode = root.mode
    }

    FileView {
        id: confFile
        onLoaded: root.restore(confFile.text())

        Component.onCompleted: {
            if (AppPaths.homeDir !== "")
                confFile.path = root.confPath
        }
    }

    Connections {
        target: AppPaths
        function onHomeDirChanged() {
            if (AppPaths.homeDir !== "")
                confFile.path = root.confPath
        }
    }

    Process {
        id: applyRunner
        command: ["true"]
    }

    IpcHandler {
        target: "caffeine"

        function toggle(): void { root.toggle() }

        function mode(name: string): void {
            const n = String(name ?? "").toLowerCase()
            if (n === "full" || n === "1")
                root.setMode(root.full)
            else if (n === "lock" || n === "lock-only" || n === "2")
                root.setMode(root.lockOnly)
            else if (n === "off" || n === "0")
                root.setMode(root.off)
        }
    }
}

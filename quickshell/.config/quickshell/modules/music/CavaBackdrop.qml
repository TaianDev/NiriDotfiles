import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell.Io
import "../../core"
import "../../services"

Item {
    id: root

    property bool  shown: true
    property bool  animating: true
    property real  radius: 14
    property int   barCount: SettingsService.cavaBars
    property var   barHeights: []

    // Generated from Settings so the tracked assets/cava_bar.conf is left alone.
    readonly property string configPath: AppPaths.homeDir + "/.local/state/quickshell/cava_bar.conf"

    readonly property string configText:
        "[general]\n" +
        "framerate = 60\n" +
        "bars = " + root.barCount + "\n" +
        "sensitivity = " + SettingsService.cavaSensitivity + "\n" +
        "\n[input]\n" +
        "method = pulse\n" +
        "source = auto\n" +
        "\n[output]\n" +
        "method = raw\n" +
        "raw_target = /dev/stdout\n" +
        "data_format = ascii\n" +
        "ascii_max_range = 7\n"

    Process {
        id: confWriter
        command: ["bash", "-c", "mkdir -p \"$1\" && printf '%s' \"$2\" > \"$3\"",
                  "cava-conf",
                  AppPaths.homeDir + "/.local/state/quickshell",
                  root.configText,
                  root.configPath]
    }

    function writeConfig() {
        if (root.configPath === "" || AppPaths.homeDir === "")
            return
        confWriter.running = false
        confWriter.running = true
    }

    function restartCava() {
        root.writeConfig()
        if (cavaProc.running)
            cavaProc.running = false
        restartTimer.restart()
    }

    onBarCountChanged: {
        root.barHeights = root.idleBars()
        root.restartCava()
    }

    Connections {
        target: SettingsService
        function onCavaSensitivityChanged() { root.restartCava() }
    }

    Connections {
        target: AppPaths
        function onHomeDirChanged() { root.restartCava() }
    }

    opacity: root.shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }

    function idleBars() {
        const idle = []
        for (let i = 0; i < root.barCount; i++)
            idle.push(0)
        return idle
    }

    function parseLine(line) {
        const trimmed = line.trim().replace(/;$/, "")
        if (trimmed.length === 0)
            return

        const parts = trimmed.split(";")
        const next = []
        const max = 7

        for (let i = 0; i < root.barCount; i++) {
            const raw = i < parts.length ? parseInt(parts[i], 10) : 0
            next.push(isNaN(raw) ? 0 : Math.max(0, Math.min(1, raw / max)))
        }

        root.barHeights = next
    }

    Process {
        id: cavaProc
        running: root.shown && root.animating
        command: ["cava", "-p", root.configPath]

        stdout: SplitParser {
            onRead: data => {
                if (root.animating)
                    root.parseLine(data)
            }
        }

        onExited: restartTimer.restart()
    }

    Timer {
        id: restartTimer
        interval: 1500
        repeat: false
        onTriggered: {
            if (root.shown && root.animating && !cavaProc.running)
                cavaProc.running = true
        }
    }

    onAnimatingChanged: {
        if (!root.animating)
            root.barHeights = root.idleBars()
    }

    onShownChanged: {
        if (!root.shown)
            root.barHeights = root.idleBars()
    }

    Component.onCompleted: {
        root.writeConfig()
        root.barHeights = root.idleBars()
    }

    Item {
        id: viz
        anchors.fill: parent
        clip: true
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: viz.width
                height: viz.height
                radius: root.radius
            }
        }

        Row {
            id: barRow
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 1
            opacity: root.animating ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            Repeater {
                model: root.barCount

                Item {
                    required property int index
                    width: (barRow.width - barRow.spacing * (root.barCount - 1)) / root.barCount
                    height: barRow.height

                    readonly property real level: root.barHeights.length > index
                        ? root.barHeights[index]
                        : 0

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(1, parent.width * 0.6)
                        height: parent.height * parent.level
                        radius: width / 2
                        visible: parent.level > 0.01
                        color: Qt.rgba(
                            Theme.primary.r + (Theme.secondary.r - Theme.primary.r) * parent.level,
                            Theme.primary.g + (Theme.secondary.g - Theme.primary.g) * parent.level,
                            Theme.primary.b + (Theme.secondary.b - Theme.primary.b) * parent.level,
                            0.35 + parent.level * 0.45
                        )

                        Behavior on height {
                            NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                        }
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                }
            }
        }
    }
}

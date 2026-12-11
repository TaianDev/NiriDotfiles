import QtQuick
import "../../services"

// CRT-style enter (the content grows from a thin horizontal line) and a simple
// fade out on close.
Item {
    id: root

    // Global animation toggle/speed from Settings (0 = instant).
    readonly property real _animMul: SettingsService.animations ? SettingsService.animationFactor : 0

    property bool active: false
    property real slideDistance: 16   // kept for compatibility (not animated)
    property real enterOpacity: 1
    property real enterOffset: 0

    // CRT geometry: 1 = full size, ~0 = collapsed line / dot.
    property real scaleX: 1
    property real scaleY: 1
    // Brightness flash over the content (only used on enter).
    property real flash: 0

    readonly property bool exitRunning: exitAnim.running

    default property alias content: contentHost.data

    anchors.fill: parent

    Item {
        id: contentHost
        anchors.fill: parent
        opacity: root.enterOpacity
        transform: Scale {
            origin.x: contentHost.width / 2
            origin.y: contentHost.height / 2
            xScale: root.scaleX
            yScale: root.scaleY
        }
    }

    onActiveChanged: {
        if (active) {
            root.enterOpacity = 1
            root.enterOffset = 0
            const mode = SettingsService.animations ? SettingsService.launcherAnimation : "none"
            if (mode === "none") {
                root.scaleX = 1
                root.scaleY = 1
                root.flash = 0
            } else if (mode === "fade") {
                root.scaleX = 1
                root.scaleY = 1
                root.flash = 0
                root.enterOpacity = 0
                fadeIn.restart()
            } else {
                enterAnim.restart()
            }
        } else {
            exitAnim.restart()
        }
    }

    // Launcher animation style: fade in (CRT uses enterAnim, none is instant).
    NumberAnimation {
        id: fadeIn
        target: root; property: "enterOpacity"
        from: 0; to: 1
        duration: 150 * root._animMul
        easing.type: Easing.OutQuad
    }

    // Power on: a thin horizontal line expands into the full panel + flash.
    ParallelAnimation {
        id: enterAnim
        NumberAnimation {
            target: root; property: "scaleY"
            from: 0.02; to: 1
            duration: 170 * root._animMul; easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root; property: "scaleX"
            from: 0.75; to: 1
            duration: 170 * root._animMul; easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root; property: "flash"
            from: 0.9; to: 0
            duration: 200 * root._animMul; easing.type: Easing.OutQuad
        }
    }

    // Power off: simple fade out (no CRT collapse).
    NumberAnimation {
        id: exitAnim
        target: root; property: "enterOpacity"
        from: 1; to: 0
        duration: 150 * root._animMul; easing.type: Easing.OutQuad
        onStopped: root.exitFinished()
    }

    signal exitFinished()
}

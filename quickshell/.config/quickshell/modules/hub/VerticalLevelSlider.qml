import QtQuick
import "../../core"
import "../../components"

// Slider vertical compacto para el nivel del filtro de Night.
Item {
    id: root

    property real value: 50
    property color accentColor: Theme.tertiary

    signal moved(real value)

    implicitWidth: 28
    implicitHeight: 140

    readonly property real trackTop: 12
    readonly property real trackHeight: Math.max(1, height - 24)
    readonly property real trackWidth: 10
    readonly property real _pos: Math.max(0, Math.min(1, Number(root.value ?? 0) / 100))
    property bool dragging: false
    property real dragPos: 0

    readonly property real shownPos: root.dragging ? root.dragPos : root._pos
    readonly property real thumbY: root.trackTop + (1 - root.shownPos) * root.trackHeight

    Rectangle {
        id: track
        x: (root.width - root.trackWidth) / 2
        y: root.trackTop
        width: root.trackWidth
        height: root.trackHeight
        radius: width / 2
        color: Theme.glassControlFill
        border.width: 1
        border.color: Theme.glassControlBorder
        clip: true

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.height * root.shownPos
            radius: parent.radius
            color: root.accentColor

            Behavior on height {
                enabled: !root.dragging
                NumberAnimation { duration: 80; easing.type: Easing.OutCubic }
            }
        }
    }

    Rectangle {
        id: thumb
        width: 20
        height: 20
        radius: 10
        x: (root.width - width) / 2
        y: Math.max(2, Math.min(root.height - height - 2, root.thumbY - height / 2))
        color: Theme.inkSurf
        border.width: 2
        border.color: root.accentColor

        Behavior on y {
            enabled: !root.dragging
            NumberAnimation { duration: 80; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        id: trackMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        function clamp(v) { return Math.max(0, Math.min(1, v)) }
        function positionOf(mouseY) {
            if (root.trackHeight <= 0)
                return 0
            return clamp(1 - (mouseY - root.trackTop) / root.trackHeight)
        }

        onPressed: {
            root.dragging = true
            root.dragPos = positionOf(mouse.y)
            throttle.pendingValue = root.dragPos * 100
            throttle.restart()
        }
        onPositionChanged: {
            if (!root.dragging)
                return
            root.dragPos = positionOf(mouse.y)
            throttle.pendingValue = root.dragPos * 100
            throttle.restart()
        }
        onReleased: {
            if (!root.dragging)
                return
            root.moved(root.dragPos * 100)
            root.dragging = false
            throttle.stop()
            throttle.pendingValue = -1
        }
        onCanceled: {
            root.dragging = false
            throttle.stop()
            throttle.pendingValue = -1
        }
    }

    Timer {
        id: throttle
        interval: 60
        property real pendingValue: -1
        onTriggered: {
            if (pendingValue >= 0) {
                root.moved(pendingValue)
                pendingValue = -1
            }
        }
    }
}

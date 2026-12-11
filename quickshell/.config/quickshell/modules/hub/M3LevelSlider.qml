import QtQuick
import "../../core"
import "../../components"

// Slider M3 compacto e independiente:
// cápsula tenue, relleno con corte recto, línea vertical y burbuja de lectura.
Item {
    id: root

    property string iconSource: ""
    property string mutedIconSource: ""
    property color accentColor: Theme.primary
    property real value: 0
    property bool muted: false
    property bool canMute: false
    property bool enabled: true

    signal moved(real value)
    signal toggleMuteClicked()

    implicitWidth: 260
    implicitHeight: 30
    opacity: root.enabled ? 1 : 0.45

    readonly property real _pos: Math.max(0, Math.min(1, Number(root.value ?? 0) / 100))
    readonly property real rangeStart: 10
    readonly property real rangeEnd: Math.max(root.rangeStart, width - 44)
    readonly property real rangeWidth: Math.max(0, root.rangeEnd - root.rangeStart)
    readonly property real shownPos: trackMa.dragging ? trackMa.dragPos : root._pos
    readonly property real thumbX: root.rangeStart + root.shownPos * root.rangeWidth
    readonly property real shownValue: root.shownPos * 100

    // Cápsula de fondo propia y muy tenue.
    Rectangle {
        id: capsule
        anchors.fill: parent
        radius: height / 2
        color: Theme.surfaceControlFillFor(root.accentColor)
        border.width: Theme.surfaceBorderWidth
        border.color: Theme.surfaceControlBorderFor(root.accentColor)
    }

    // Relleno activo: extremo izquierdo redondeado por la cápsula y corte
    // vertical recto justo antes de la línea indicadora.
    Item {
        id: fillClip
        x: 0
        y: 1
        width: Math.max(0, root.thumbX - 2)
        height: parent.height - 2
        clip: true

        Rectangle {
            width: root.width
            height: fillClip.height
            radius: height / 2
            color: root.muted
                ? Theme.alpha(Theme.inkSurf, 0.22)
                : Theme.alpha(root.accentColor, 0.92)
        }
    }

    // Indicador de nivel: línea vertical fina que abarca todo el interior.
    Rectangle {
        id: thumbLine
        x: root.thumbX - width / 2
        y: 1
        width: 2
        height: parent.height - 2
        radius: 1
        color: Theme.inkSurf
        opacity: 0.88
    }

    // Icono en la zona derecha.
    SvgIcon {
        id: icon
        x: root.width - 24
        anchors.verticalCenter: parent.verticalCenter
        source: root.muted && root.mutedIconSource !== ""
            ? root.mutedIconSource : root.iconSource
        size: 14
        tint: root.muted
            ? Theme.alpha(Theme.inkSurfVar, 0.45)
            : Theme.inkSurf
        opacity: root.enabled ? 0.82 : 0.45
    }

    MouseArea {
        id: trackMa
        anchors.fill: parent
        hoverEnabled: root.enabled
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor

        property bool dragging: false
        property real dragPos: 0

        function clamp(v) { return Math.max(0, Math.min(1, v)) }
        function positionOf(mouseX) {
            if (root.rangeWidth <= 0)
                return 0
            return clamp((mouseX - root.rangeStart) / root.rangeWidth)
        }

        onPressed: {
            dragging = true
            dragPos = positionOf(mouse.x)
            throttle.pendingValue = dragPos * 100
            throttle.restart()
        }
        onPositionChanged: {
            if (!dragging)
                return
            dragPos = positionOf(mouse.x)
            throttle.pendingValue = dragPos * 100
            throttle.restart()
        }
        onReleased: {
            if (!dragging)
                return
            root.moved(dragPos * 100)
            dragging = false
            throttle.stop()
            throttle.pendingValue = -1
        }
        onCanceled: {
            dragging = false
            throttle.stop()
            throttle.pendingValue = -1
        }
    }

    MouseArea {
        id: iconMa
        x: root.width - 32
        y: 0
        width: 32
        height: parent.height
        enabled: root.enabled
        hoverEnabled: enabled
        cursorShape: root.canMute ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (root.canMute)
                root.toggleMuteClicked()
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

    // Burbuja de lectura: independiente, centrada sobre la línea y visible
    // solo durante hover o arrastre.
    Rectangle {
        id: balloon
        width: valueText.implicitWidth + 12
        height: 18
        x: root.thumbX - width / 2
        y: -22
        radius: 9
        color: Theme.alpha(Theme.inkSurf, 0.92)
        opacity: (trackMa.containsMouse || trackMa.dragging || iconMa.containsMouse) ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

        AppText {
            id: valueText
            anchors.centerIn: parent
            text: Math.round(root.shownValue) + "%"
            color: Theme.surface
            font.pixelSize: 8
            font.weight: Font.DemiBold
        }
    }
}

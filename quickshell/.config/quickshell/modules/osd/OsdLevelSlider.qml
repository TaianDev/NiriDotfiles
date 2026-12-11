import QtQuick
import "../../core"
import "../../components"

// Slider display-only con la geometría del slider grueso del Home.
Item {
    id: root

    property real value: 0
    property bool muted: false
    property string iconSource: ""
    property string mutedIconSource: ""
    property color accentColor: Theme.primary

    implicitWidth: 260
    implicitHeight: 30

    readonly property real _pos: Math.max(0, Math.min(1, Number(root.value ?? 0) / 100))
    readonly property real rangeStart: 10
    readonly property real rangeEnd: Math.max(root.rangeStart, width - 44)
    readonly property real rangeWidth: Math.max(0, root.rangeEnd - root.rangeStart)
    readonly property real thumbX: root.rangeStart + root._pos * root.rangeWidth

    Rectangle {
        id: capsule
        anchors.fill: parent
        radius: height / 2
        color: Theme.glassControlFillFor(root.accentColor)
        border.width: 1
        border.color: Theme.glassControlBorderFor(root.accentColor)
    }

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

    Rectangle {
        x: root.thumbX - width / 2
        y: 1
        width: 2
        height: parent.height - 2
        radius: 1
        color: Theme.inkSurf
        opacity: 0.88
    }

    SvgIcon {
        x: root.width - 24
        anchors.verticalCenter: parent.verticalCenter
        source: root.muted && root.mutedIconSource !== ""
            ? root.mutedIconSource : root.iconSource
        size: 14
        tint: root.muted
            ? Theme.alpha(Theme.inkSurfVar, 0.45)
            : Theme.inkSurf
        opacity: 0.82
    }
}

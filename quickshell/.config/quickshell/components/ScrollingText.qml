import QtQuick
import "../core"

Item {
    id: root

    property string text:        ""
    property int    maxWidth:    60
    property color  color:       Theme.inkSurf
    property int    fontSize:    11
    property int    scrollSpeed: 38
    // Center the text when it fits instead of leaving it left-aligned.
    property bool   centerWhenFits: false

    width:  maxWidth
    height: textItem.implicitHeight
    clip:   true

    readonly property bool needsScroll: textItem.implicitWidth > maxWidth

    readonly property real restingX: root.centerWhenFits
        ? Math.max(0, (root.width - textItem.implicitWidth) / 2)
        : 0

    readonly property real scrollExtent: textItem.implicitWidth + 20
    property real _x: 0
    property real _lastTick: 0

    // Restart the marquee whenever the text width changes. The marquee runs at
    // a fixed 30 fps timer and moves by elapsed time so the speed stays
    // constant regardless of frame rate. Short titles reset to the center.
    function resync() {
        scrollTimer.stop()
        if (root.needsScroll) {
            root._x = 0
            root._lastTick = Date.now()
            scrollTimer.start()
        } else {
            root._x = root.restingX
        }
    }

    Component.onCompleted: resync()
    onNeedsScrollChanged: resync()

    AppText {
        id: textItem
        text:           root.text
        color:          root.color
        font.pixelSize: root.fontSize
        x:              root._x
        y:              0
        layer.enabled:  root.needsScroll

        onImplicitWidthChanged: root.resync()
    }

    AppText {
        visible:        root.needsScroll
        text:           root.text
        color:          root.color
        font.pixelSize: root.fontSize
        x:              textItem.x + textItem.implicitWidth + 20
        y:              0
        layer.enabled:  root.needsScroll
    }

    Timer {
        id: scrollTimer
        interval: 33
        repeat: true

        onTriggered: {
            const now = Date.now()
            let dt = (now - root._lastTick) / 1000
            root._lastTick = now
            if (dt > 0.1)
                dt = 0.1
            root._x -= root.scrollSpeed * dt
            if (-root._x >= root.scrollExtent)
                root._x = 0
        }
    }
}

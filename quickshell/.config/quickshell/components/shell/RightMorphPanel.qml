import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../../core"
import "../../services"
import "."

// Shell común para paneles que nacen como píldora pegados al borde derecho:
// morph tipo toast, silueta cóncava y superficie siempre mapeada.
PanelWindow {
    id: root

    required property var screen
    required property bool open

    property string popupId: ""
    property string panelNamespace: "flare_right_morph"
    property int panelWidth: 374
    property int panelHeight: 190
    property int panelMaxHeight: 480
    property color panelColor: Theme.panelShade
    property real tc: 14
    property real br: 16

    default property alias content: contentWrap.data

    readonly property real expandedW: panelWidth - tc
    readonly property real expandedH: panelHeight

    property real boxW: 60
    property real boxH: 28
    property bool expanded: false
    property bool closing: false
    readonly property bool morphing: enterAnim.running || exitAnim.running

    anchors {
        top: true
        right: true
    }

    implicitWidth: panelWidth
    implicitHeight: panelMaxHeight

    color: "transparent"
    exclusiveZone: 0
    surfaceFormat.opaque: false
    WlrLayershell.namespace: panelNamespace + "_" + (screen ? screen.name : "none")
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    visible: true

    mask: Region {
        x: 0
        y: 0
        width: root.open ? root.panelWidth : 0
        height: root.open ? root.panelHeight : 0
    }

    function requestFocus() {
        if (root.open)
            focusHost.forceActiveFocus()
    }

    Timer {
        id: focusRetry
        interval: 50
        repeat: false
        onTriggered: root.requestFocus()
    }

    onOpenChanged: {
        if (root.open) {
            root.closing = false
            exitAnim.stop()
            if (!root.expanded && box.opacity < 0.01) {
                root.boxW = 60
                root.boxH = 28
                box.opacity = 0
                contentWrap.opacity = 0
            }
            Qt.callLater(root.requestFocus)
            focusRetry.restart()
            enterAnim.restart()
        } else {
            focusRetry.stop()
            if (root.expanded || root.boxW > 60.5 || box.opacity > 0.01) {
                root.expanded = false
                root.closing = true
                enterAnim.stop()
                exitAnim.restart()
            }
        }
    }

    onPanelHeightChanged: {
        if (root.expanded && !root.closing)
            root.boxH = root.panelHeight
    }

    Behavior on boxH {
        enabled: root.expanded && !root.morphing
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
    }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation {
            target: root; property: "boxW"
            to: root.expandedW
            duration: 340; easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root; property: "boxH"
            to: root.expandedH
            duration: 340; easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: box; property: "opacity"
            to: 1
            duration: 200; easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: contentWrap; property: "opacity"
            to: 1
            duration: 240; easing.type: Easing.OutCubic
        }
        onFinished: {
            root.expanded = true
            root.boxH = root.expandedH
            root.requestFocus()
        }
    }

    ParallelAnimation {
        id: exitAnim
        NumberAnimation {
            target: box; property: "opacity"
            to: 0
            duration: 160; easing.type: Easing.InCubic
        }
        NumberAnimation {
            target: root; property: "boxW"
            to: 60
            duration: 200; easing.type: Easing.InCubic
        }
        NumberAnimation {
            target: root; property: "boxH"
            to: 28
            duration: 200; easing.type: Easing.InCubic
        }
        NumberAnimation {
            target: contentWrap; property: "opacity"
            to: 0
            duration: 160; easing.type: Easing.InCubic
        }
        onFinished: {
            root.closing = false
            root.boxW = 0
            root.boxH = 0
        }
    }

    PopupEscCapture {
        active: root.open
        popupId: root.popupId

        Item {
            id: focusHost
            anchors.fill: parent
            focus: root.open

            Keys.priority: Keys.BeforeItem
            Keys.onEscapePressed: (event) => {
                event.accepted = true
                PopupManager.closeActive()
            }

            Item {
                id: box
                x: root.panelWidth - root.boxW
                y: 0
                width: root.boxW
                height: root.boxH
                opacity: 0

                Shape {
                    id: shape
                    x: -root.tc
                    y: 0
                    width: box.width + root.tc
                    height: box.height
                    antialiasing: true

                    readonly property real w: width
                    readonly property real h: height
                    readonly property real tcEff: Math.max(0, Math.min(root.tc, w / 2))
                    readonly property real brEff: Math.max(0, Math.min(root.br, h / 2))

                    ShapePath {
                        fillColor: root.panelColor
                        strokeWidth: 0

                        startX: shape.tcEff; startY: shape.tcEff
                        PathQuad { x: 0; y: 0; controlX: shape.tcEff; controlY: 0 }
                        PathLine { x: shape.w - shape.brEff; y: 0 }
                        PathQuad { x: shape.w; y: shape.brEff; controlX: shape.w; controlY: 0 }
                        PathLine { x: shape.w; y: shape.h - shape.brEff }
                        PathQuad { x: shape.w - shape.brEff; y: shape.h; controlX: shape.w; controlY: shape.h }
                        PathLine { x: shape.tcEff + shape.brEff; y: shape.h }
                        PathQuad { x: shape.tcEff; y: shape.h - shape.brEff; controlX: shape.tcEff; controlY: shape.h }
                        PathLine { x: shape.tcEff; y: shape.tcEff }
                    }
                }

                Item {
                    id: contentClip
                    x: 0
                    y: 0
                    width: box.width
                    height: box.height
                    clip: true

                    Item {
                        id: contentWrap
                        x: root.boxW - root.expandedW
                        y: 0
                        width: root.expandedW
                        height: root.panelHeight
                        opacity: 0
                        enabled: root.expanded
                    }
                }
            }
        }
    }
}

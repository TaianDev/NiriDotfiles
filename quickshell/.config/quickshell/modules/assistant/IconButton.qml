import QtQuick
import "../../core"
import "../../components"

Item {
    id: root

    property string iconSource: ""
    property int iconSize: 14
    property color iconColor: Theme.inkSurfVar
    property int buttonSize: 32
    property color backgroundColor: Theme.surfaceControlFillAssistant(Theme.glassAccentTranslator)
    property color hoverColor: Theme.surfaceHoverAssistant(Theme.glassAccentTranslator)
    property string tooltip: ""
    property bool tooltipAlignRight: false

    signal clicked()

    implicitWidth: root.buttonSize
    implicitHeight: root.buttonSize

    Item {
        anchors.fill: parent
        scale: ma.pressed ? 0.88 : 1.0
        Behavior on scale {
            NumberAnimation {
                duration: 120
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: ma.containsMouse ? root.hoverColor : root.backgroundColor
            border.width: Theme.surfaceBorderWidth
            border.color: Theme.surfaceControlBorderAssistant(Theme.glassAccentTranslator)
            Behavior on color { ColorAnimation { duration: 150 } }

            SurfaceHighlight { cornerRadius: parent.radius; strength: Theme.glassHighlight }
        }

        SvgIcon {
            anchors.centerIn: parent
            source: root.iconSource
            size: root.iconSize
            tint: ma.containsMouse ? Theme.inkSurf : root.iconColor
            Behavior on tint { ColorAnimation { duration: 150 } }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: {
            if (root.tooltip !== "")
                tipTimer.restart()
        }
        onExited: {
            tipTimer.stop()
            tip.visible = false
        }
        onClicked: {
            tipTimer.stop()
            tip.visible = false
            root.clicked()
        }
    }

    Rectangle {
        id: tip
        z: 1000
        visible: false
        x: root.tooltipAlignRight ? root.width - width : 0
        y: -height - 6
        width: tipLabel.implicitWidth + 18
        height: tipLabel.implicitHeight + 10
        radius: 8
        color: Theme.panelShade
        border.width: Theme.surfaceBorderWidth
        border.color: Theme.surfaceOverlay(Theme.glassAccentTranslator, 0.50)
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        AppText {
            id: tipLabel
            x: 9
            y: 5
            text: root.tooltip
            color: Theme.inkSurf
            font.pixelSize: 10
            font.weight: Font.Medium
        }
    }

    Timer {
        id: tipTimer
        interval: 300
        repeat: false
        onTriggered: {
            if (ma.containsMouse && root.tooltip !== "")
                tip.visible = true
        }
    }
}

import QtQuick
import "../../core"
import "../../components"

// Rounded tinted icon used as the visual anchor of a network card.
Rectangle {
    id: root

    property string icon: ""
    property color accent: Theme.primary
    property int size: 36

    width: size
    height: size
    radius: size / 2
    color: Theme.glassMode ? Theme.surfaceOverlay(root.accent, 0.15) : Theme.surfaceContainerHighest
    border.width: Theme.surfaceBorderWidth
    border.color: Theme.glassMode ? Theme.surfaceOverlay(root.accent, 0.20) : Theme.outlineVariant

    SvgIcon {
        anchors.centerIn: parent
        source: root.icon
        size: Math.round(root.size * 0.47)
        tint: root.accent
    }
}

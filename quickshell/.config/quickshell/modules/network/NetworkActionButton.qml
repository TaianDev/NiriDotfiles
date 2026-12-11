import QtQuick
import "../../core"
import "../../components"

// Small Material You action used by the network rows.
Rectangle {
    id: root

    property string label: ""
    property string icon: ""
    property bool accent: false
    property bool danger: false
    property bool iconOnly: false

    signal clicked()

    implicitWidth: root.iconOnly ? 26 : row.implicitWidth + 20
    implicitHeight: 26
    radius: 13
    opacity: root.enabled ? 1 : 0.42

    color: {
        if (Theme.glassMode) {
            if (root.danger)
                return Theme.surfaceOverlay(Theme.errContainer, ma.containsMouse ? 0.55 : 0.32)
            if (root.accent)
                return Theme.surfaceOverlay(Theme.primary, ma.containsMouse ? 0.30 : 0.18)
            return ma.containsMouse
                ? Theme.surfaceOverlay(Theme.inkSurf, 0.12)
                : Theme.surfaceOverlay(Theme.surfaceVariant, 0.45)
        }
        if (root.danger)
            return ma.containsMouse ? Theme.hoverOn(Theme.errContainer) : Theme.errContainer
        if (root.accent)
            return ma.containsMouse ? Theme.hoverOn(Theme.primaryContainer) : Theme.primaryContainer
        return ma.containsMouse ? Theme.hoverOn(Theme.surfaceContainerHighest) : Theme.surfaceContainerHighest
    }
    border.width: Theme.surfaceBorderWidth
    border.color: Theme.glassMode
        ? (root.danger
            ? Theme.surfaceOverlay(Theme.err, 0.18)
            : root.accent
                ? Theme.surfaceOverlay(Theme.primary, 0.24)
                : Theme.surfaceOverlay(Theme.outlineVariant, 0.55))
        : Theme.outlineVariant
    Behavior on color { ColorAnimation { duration: 120 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5

        SvgIcon {
            visible: root.icon !== ""
            source: root.icon
            size: 12
            tint: root.danger
                ? (Theme.glassMode ? Theme.softError : Theme.inkErrCont)
                : root.accent
                    ? (Theme.glassMode ? Theme.primary : Theme.inkPrimCont)
                    : Theme.inkSurfVar
            anchors.verticalCenter: parent.verticalCenter
        }

        AppText {
            visible: root.label !== ""
            text: root.label
            color: root.danger
                ? (Theme.glassMode ? Theme.softError : Theme.inkErrCont)
                : root.accent
                    ? (Theme.glassMode ? Theme.primary : Theme.inkPrimCont)
                    : Theme.inkSurfVar
            font.pixelSize: 10
            font.weight: root.accent || root.danger ? Font.DemiBold : Font.Normal
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}

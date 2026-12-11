import QtQuick
import "../../core"
import "../../components"

// Tarjeta glass del hub de red: mismo gradiente y borde tenue que las del Home.
// `danger` conserva el tinte de error para los avisos.
Rectangle {
    id: root

    property bool danger: false
    property color accent: Theme.glassAccentWifi

    radius: 12
    color: root.danger
        ? (Theme.glassMode ? Theme.surfaceOverlay(Theme.errContainer, 0.20) : Theme.errContainer)
        : Theme.surfaceFillFor(root.accent)
    border.width: Theme.containerBorderWidth
    border.color: root.danger
        ? (Theme.glassMode ? Theme.surfaceOverlay(Theme.err, 0.40) : Theme.surfaceContainerBorderError())
        : Theme.surfaceContainerBorderFor(root.accent)

    SurfaceHighlight {
        cornerRadius: parent.radius
        tint: root.danger ? Theme.err : Theme.inkSurf
        strength: root.danger ? 0.12 : Theme.glassHighlight
    }
}

import QtQuick
import "../core"

// Línea superior de 1 px que aporta el brillo del glass sin gradientes.
// Se inserta como primer hijo de la superficie para quedar bajo el contenido.
Rectangle {
    id: root

    property real cornerRadius: 12
    property color tint: Theme.inkSurf
    property real strength: Theme.glassHighlight

    anchors.top: parent.top
    anchors.topMargin: 1
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: root.cornerRadius
    anchors.rightMargin: root.cornerRadius
    height: 1
    color: Theme.alpha(root.tint, root.strength)
}

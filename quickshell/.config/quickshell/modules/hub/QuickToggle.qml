import QtQuick
import "../../core"
import "../../components"

// Tile glass de ajustes rápidos: pin superior derecho y contenido inferior izquierdo.
Item {
    id: root

    property string iconSource: ""
    property string activeIconSource: ""
    property bool active: false
    property color accentColor: Theme.primary
    property string label: ""
    property string accessibleName: ""
    property bool showDetails: false

    signal clicked()
    signal detailsClicked()

    implicitWidth: 75
    implicitHeight: 62

    Accessible.role: Accessible.Button
    Accessible.name: root.accessibleName !== "" ? root.accessibleName : root.label

    Rectangle {
        id: tile
        anchors.fill: parent
        radius: 12
        color: root.active
            ? Theme.alpha(root.accentColor, 0.30)
            : Theme.glassControlFill
        border.width: 1
        border.color: root.active
            ? Theme.alpha(root.accentColor, 0.65)
            : Theme.glassControlBorder
        scale: ma.containsMouse && !detailsMa.containsMouse ? 1.03 : 1.0

        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        GlassHighlight {
            cornerRadius: parent.radius
            tint: root.active ? root.accentColor : Theme.inkSurf
            strength: root.active ? 0.14 : Theme.glassHighlight
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Theme.hoverLayer()
            opacity: ma.containsMouse ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }

        SvgIcon {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 6
            anchors.rightMargin: 6
            source: AppPaths.iconsDir + "pin.svg"
            size: 11
            tint: root.active ? root.accentColor : Theme.inkSurfVar
            opacity: root.active ? 0.82 : 0.42
        }

        Column {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: 6
            anchors.bottomMargin: 5
            spacing: 1

            SvgIcon {
                source: root.active && root.activeIconSource !== ""
                    ? root.activeIconSource : root.iconSource
                size: 18
                tint: root.active ? root.accentColor : Theme.inkSurfVar
                opacity: root.active ? 1 : 0.72
            }

            Row {
                width: tile.width - 12
                spacing: 2

                AppText {
                    id: labelText
                    width: Math.min(implicitWidth, parent.width
                        - (detailsIcon.visible ? detailsIcon.width + parent.spacing : 0))
                    text: root.label
                    color: root.active ? Theme.inkSurf : Theme.inkSurfVar
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                SvgIcon {
                    id: detailsIcon
                    visible: root.showDetails
                    source: AppPaths.iconsDir + "chevron-right.svg"
                    size: 10
                    tint: root.active ? root.accentColor : Theme.inkSurfVar
                    opacity: 0.75
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    // Zona independiente del chevron: abre los modos sin activar el tile.
    MouseArea {
        id: detailsMa
        visible: root.showDetails
        z: 2

        x: 6 + labelText.width
        y: tile.height - 22
        width: 20
        height: 20
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.detailsClicked()
    }
}

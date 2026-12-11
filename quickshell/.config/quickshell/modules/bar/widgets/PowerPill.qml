import QtQuick
import Quickshell
import "../../../components"
import "../../../core"
import "../../../services"

Item {
    id: root

    property string iconsPath: AppPaths.iconsDir
    property int iconSize: 16

    implicitWidth: 28
    implicitHeight: 28

    SvgIcon {
        anchors.centerIn: parent
        source: root.iconsPath + "power.svg"
        size: root.iconSize
        tint: Theme.softError
        opacity: ma.containsMouse ? 0.65 : 1.0
        Behavior on opacity { ColorAnimation { duration: 150 } }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: SessionService.togglePanel()
    }
}

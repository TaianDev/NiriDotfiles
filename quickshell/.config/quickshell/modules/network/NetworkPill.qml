import QtQuick
import QtQuick.Layouts
import "../../core"
import "../../services"
import "../../components"
import "popup"

PillBase {
    gradient: true
    id: root

    property var hostWindow: null
    property string iconsPath: Qt.resolvedUrl("../../assets/icons/")
    property bool isOpened: false

    readonly property string popupId: PopupManager.networkId + ":"
        + (root.hostWindow && root.hostWindow.screen ? root.hostWindow.screen.name : "none")

    property real rxSpeed: SystemMonitorService.rxSpeed
    property real txSpeed: SystemMonitorService.txSpeed

    function togglePopup() {
        if (root.isOpened) {
            root.isOpened = false
            return
        }
        PopupManager.openExclusive(root.popupId)
        root.isOpened = true
    }

    onIsOpenedChanged: {
        if (!root.isOpened)
            PopupManager.notifyClosed(root.popupId)
    }

    Connections {
        target: PopupManager
        function onCloseRequested(id) {
            if (id === root.popupId)
                root.isOpened = false
        }
    }

    content: RowLayout {
        id: contentRow
        spacing: 10

        WifiModule {
            iconsPath: root.iconsPath
            rxSpeed:   root.rxSpeed
            txSpeed:   root.txSpeed
        }

        Rectangle {
            width: 1; height: 14
            color: Theme.alpha(Theme.outline, 0.4)
        }

        BluetoothModule {
            iconsPath: root.iconsPath
        }
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onTapped: root.togglePopup()
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../core"
import "../../services"
import "../../components"
import "../../components/shell"
import "."

// Panel de notificaciones sobre el shell compartido de morph derecho.
RightMorphPanel {
    id: panel

    open: NotificationService.panelOpen
    popupId: PopupManager.notificationsId
    panelNamespace: "flare_notifications"
    panelWidth: 374
    panelHeight: panel.desiredHeight
    panelMaxHeight: panel.maxPanelHeight

    readonly property int headerH: 30
    readonly property int vPad: 10
    readonly property int gap: 6
    readonly property int headerBlock: vPad * 2 + headerH + gap
    readonly property int maxPanelHeight: Math.min(480,
        Math.max(240, (screen ? screen.height : 1080) - 100))
    readonly property int minPanelHeight: 190
    readonly property int emptyListHeight: 134
    readonly property real maxListHeight: maxPanelHeight - headerBlock

    readonly property real listHeight: notifModel.count === 0
        ? emptyListHeight
        : Math.min(notifList.contentHeight, maxListHeight)
    readonly property real desiredHeight: Math.max(minPanelHeight,
        Math.min(maxPanelHeight, headerBlock + listHeight))

    ListModel { id: notifModel }

    function rebuildSortedList() {
        const list = NotificationService.notifications.values.slice()
        list.sort((a, b) => NotificationService.receivedAt(b) - NotificationService.receivedAt(a))

        var i = notifModel.count - 1
        while (i >= 0) {
            var existing = notifModel.get(i).notification
            if (list.indexOf(existing) < 0)
                notifModel.remove(i, 1)
            i--
        }

        for (var j = 0; j < list.length; j++) {
            var newNotif = list[j]
            var found = false
            for (var k = 0; k < notifModel.count; k++) {
                if (notifModel.get(k).notification === newNotif) {
                    found = true
                    break
                }
            }
            if (!found) {
                var insertPos = 0
                while (insertPos < notifModel.count) {
                    var existing = notifModel.get(insertPos).notification
                    if (NotificationService.receivedAt(newNotif) > NotificationService.receivedAt(existing))
                        break
                    insertPos++
                }
                notifModel.insert(insertPos, { notification: newNotif })
            }
        }
    }

    Component.onCompleted: Qt.callLater(rebuildSortedList)

    Connections {
        target: NotificationService
        function onListChanged() {
            Qt.callLater(rebuildSortedList)
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: panel.vPad

        Item {
            id: header
            width: parent.width
            height: panel.headerH

            RowLayout {
                anchors.fill: parent
                spacing: 8

                Rectangle {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    Layout.alignment: Qt.AlignVCenter
                    radius: 8
                    color: Theme.primaryContainer

                    SvgIcon {
                        anchors.centerIn: parent
                        source: AppPaths.iconsDir + "notifications.svg"
                        size: 16
                        tint: Theme.inkPrimCont
                    }
                }

                AppText {
                    Layout.alignment: Qt.AlignVCenter
                    text: "Notifications"
                    color: Theme.inkSurf
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }

                Item { Layout.fillWidth: true }

                Item {
                    visible: notifModel.count > 0
                    Layout.preferredWidth: clearLabel.implicitWidth + 8
                    Layout.preferredHeight: 26
                    Layout.alignment: Qt.AlignVCenter

                    AppText {
                        id: clearLabel
                        anchors.centerIn: parent
                        text: "Clear All"
                        color: clearMa.containsMouse ? Theme.primary : Theme.inkSurfVar
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        opacity: clearMa.containsMouse ? 1 : 0.85
                    }

                    MouseArea {
                        id: clearMa
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: NotificationService.dismissAll()
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    Layout.alignment: Qt.AlignVCenter
                    radius: 12
                    color: closePanelMa.containsMouse
                           ? Theme.outlineVariant
                           : "transparent"

                    AppText {
                        anchors.centerIn: parent
                        text: "×"
                        color: Theme.inkSurfVar
                        font.pixelSize: 16
                    }

                    MouseArea {
                        id: closePanelMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: NotificationService.closePanel()
                    }
                }
            }
        }

        Item {
            id: listHost
            anchors.top: header.bottom
            anchors.topMargin: panel.gap
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            ListView {
                id: notifList
                anchors.fill: parent
                clip: true
                spacing: 6
                model: notifModel
                boundsBehavior: Flickable.StopAtBounds

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 3

                    contentItem: Rectangle {
                        implicitWidth: 3
                        radius: 1.5
                        color: Theme.alpha(Theme.primary, 0.35)
                    }

                    background: Item { }
                }

                add: Transition {
                    PropertyAction { property: "x"; value: notifList.width }
                    NumberAnimation {
                        property: "x"
                        to: 0
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }

                removeDisplaced: Transition {
                    NumberAnimation {
                        properties: "y"
                        duration: 200
                        easing.type: Easing.OutQuad
                    }
                }

                delegate: NotificationCard {
                    required property var modelData
                    required property int index
                    width: notifList.width
                    notification: modelData
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 6
                width: parent.width - 32
                visible: notifModel.count === 0
                opacity: visible ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 160 } }

                SvgIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: AppPaths.iconsDir + "notifications.svg"
                    size: 28
                    tint: Theme.inkSurfVar
                    opacity: 0.28
                }

                AppText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No Notifications"
                    color: Theme.inkSurfVar
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    horizontalAlignment: Text.AlignHCenter
                }

                AppText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width
                    text: "New alerts will show up here"
                    color: Theme.inkSurfVar
                    font.pixelSize: 11
                    opacity: 0.65
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}

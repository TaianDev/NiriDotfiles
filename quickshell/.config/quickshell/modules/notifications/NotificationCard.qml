pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import "../../core"
import "../../services"
import "../../components"

Item {
    id: card

    required property var notification

    readonly property string iconSrc: NotificationService.resolveIcon(notification)
    readonly property bool isCritical: notification?.urgency === NotificationUrgency.Critical
    readonly property string timeLabel: NotificationService.formatTimeAgo(
        NotificationService.receivedAt(notification))
    readonly property string bodyText: NotificationService.formatBody(notification?.body)
    readonly property bool hasBody: bodyText !== ""
    readonly property bool hasImage: NotificationService.resolveImage(notification) !== ""
    readonly property bool hasActions: (notification?.actions?.length ?? 0) > 0

    width: ListView.view ? ListView.view.width : 340
    implicitHeight: surface.implicitHeight
    height: implicitHeight

    property bool _dismissing: false

    ParallelAnimation {
        id: slideOutAnimation
        NumberAnimation {
            property: "x"
            to: card.ListView.view ? card.ListView.view.width : card.width
            duration: 200
            easing.type: Easing.InCubic
        }
        NumberAnimation {
            property: "opacity"
            to: 0.0
            duration: 200
            easing.type: Easing.InCubic
        }
        onFinished: {
            card._dismissing = true
            NotificationService.dismiss(card.notification)
        }
    }

    function dismissWithAnimation() {
        if (!_dismissing)
            slideOutAnimation.start()
    }

    Rectangle {
        id: surface
        width: parent.width
        implicitHeight: content.implicitHeight + 16
        radius: 12
        color: isCritical
            ? (Theme.glassMode ? Theme.surfaceOverlay(Theme.errContainer, 0.20) : Theme.errContainer)
            : Theme.surfaceFillFor(Theme.glassAccentNotifications)
        border.width: Theme.containerBorderWidth
        border.color: isCritical
            ? (Theme.glassMode ? Theme.surfaceOverlay(Theme.err, 0.40) : Theme.surfaceContainerBorderError())
            : Theme.surfaceContainerBorderFor(Theme.glassAccentNotifications)

        SurfaceHighlight {
            cornerRadius: parent.radius
            tint: card.isCritical ? Theme.err : Theme.inkSurf
            strength: Theme.glassHighlight
        }

        ColumnLayout {
            id: content
            width: parent.width - 16
            x: 8
            y: 8
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    radius: 8
                    color: Theme.primaryContainer

                    Image {
                        id: appIconImg
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        source: card.iconSrc
                        sourceSize: Qt.size(18, 18)
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        cache: true
                        visible: card.iconSrc !== "" && status === Image.Ready
                    }

                    AppText {
                        anchors.centerIn: parent
                        text: (notification?.appName ?? "?").charAt(0).toUpperCase()
                        color: Theme.inkPrimCont
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        visible: card.iconSrc === "" || appIconImg.status === Image.Error
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        AppText {
                            Layout.fillWidth: true
                            text: notification?.appName ?? "App"
                            color: Theme.inkSurfVar
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        AppText {
                            text: card.timeLabel
                            color: Theme.inkSurfVar
                            font.pixelSize: 10
                            opacity: 0.7
                        }
                    }

                    AppText {
                        Layout.fillWidth: true
                        text: notification?.summary ?? ""
                        color: Theme.inkSurf
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        visible: text !== ""
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 24
                    Layout.preferredHeight: 24
                    radius: 12
                    color: {
                        if (closeMa.containsMouse)
                            return Theme.alpha(Theme.inkSurf, 0.12)
                        return "transparent"
                    }
                    Behavior on color { ColorAnimation { duration: 140 } }

                    AppText {
                        anchors.centerIn: parent
                        text: "×"
                        color: Theme.inkSurfVar
                        font.pixelSize: 16
                    }

                    MouseArea {
                        id: closeMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.dismissWithAnimation()
                    }
                }
            }

            AppText {
                Layout.fillWidth: true
                Layout.topMargin: hasBody ? 0 : -1
                text: card.bodyText
                color: Theme.inkSurfVar
                font.pixelSize: 12
                lineHeight: 1.3
                wrapMode: Text.WordWrap
                maximumLineCount: 4
                elide: Text.ElideRight
                visible: card.hasBody
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: card.hasImage ? 72 : 0
                Layout.maximumHeight: card.hasImage ? 72 : 0
                radius: 10
                clip: true
                color: Theme.surfaceVariant
                visible: card.hasImage

                Image {
                    anchors.fill: parent
                    source: card.hasImage ? NotificationService.resolveImage(notification) : ""
                    sourceSize: Qt.size(Math.ceil(parent.width * 2), 144)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                }
            }

            Flow {
                id: actionsFlow
                Layout.fillWidth: true
                Layout.topMargin: card.hasActions ? 2 : 0
                Layout.preferredHeight: card.hasActions ? actionsFlow.implicitHeight : 0
                Layout.maximumHeight: card.hasActions ? actionsFlow.implicitHeight : 0
                spacing: 6
                visible: card.hasActions

                Repeater {
                    model: card.hasActions ? notification.actions : []

                    Rectangle {
                        required property var modelData
                        height: 28
                        width: actionLabel.implicitWidth + 20
                        radius: 14
                        color: actionMa.containsMouse ? Theme.primaryContainer : Theme.secondaryContainer

                        AppText {
                            id: actionLabel
                            anchors.centerIn: parent
                            text: modelData?.text ?? ""
                            color: Theme.glassMode
                                ? Theme.softPrimary
                                : (actionMa.containsMouse ? Theme.inkPrimCont : Theme.inkSecCont)
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: actionMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationService.invokeAction(card.notification, modelData)
                        }
                    }
                }
            }
        }
    }
}

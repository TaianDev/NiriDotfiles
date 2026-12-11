import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../core"
import "../../services"
import "../../components"

// Sección D: tarjeta compacta con tiles rectangulares y páginas
// deslizantes para Caffeine y Night.
Rectangle {
    id: root

    implicitWidth: 184
    implicitHeight: 306
    radius: 12
    color: Theme.surfaceFillPanel(Theme.glassAccentQuickSettings)
    border.width: Theme.containerBorderWidth
    border.color: Theme.surfaceContainerBorderPanel(Theme.glassAccentQuickSettings)

    SurfaceHighlight { cornerRadius: parent.radius }

    readonly property string iconsPath: AppPaths.iconsDir
    property int page: 0                  // 0 = grid, 1 = Caffeine, 2 = Night

    Connections {
        target: HubService
        function onCloseRequested() { root.page = 0 }
        function onSectionChanged() {
            if (HubService.section !== 0)
                root.page = 0
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 4

        SectionTitle {
            Layout.alignment: Qt.AlignHCenter
            icon: "widgets.svg"
            label: "Quick settings"
            fontSize: 12
        }

        Item {
            id: pagesHost
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Row {
                id: pages
                width: pagesHost.width * 3
                height: pagesHost.height
                x: -root.page * pagesHost.width

                Behavior on x {
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }

                Flickable {
                    id: scroll
                    width: pagesHost.width
                    height: pagesHost.height
                    clip: true
                    contentWidth: width
                    contentHeight: grid.height + 6
                    boundsBehavior: Flickable.StopAtBounds

                    ScrollBar.vertical: ScrollBar {
                        policy: ScrollBar.AsNeeded
                        width: 3

                        contentItem: Rectangle {
                            implicitWidth: 3
                            radius: 2
                            color: Theme.alpha(Theme.primary, 0.45)
                        }

                        background: Item { }
                    }

                    Grid {
                        id: grid
                        width: 156
                        x: (scroll.width - width) / 2
                        y: 3
                        columns: 2
                        rowSpacing: 6
                        columnSpacing: 6

                        QuickToggle {
                            width: 75
                            height: 62
                            label: "Wi-Fi"
                            accessibleName: "Wi-Fi"
                            iconSource: root.iconsPath + "no-wifi.svg"
                            activeIconSource: root.iconsPath + "wifi-full1.svg"
                            active: NetworkStatusService.wifiEnabled
                            accentColor: Theme.primary
                            onClicked: NetworkStatusService.setWifiEnabled(!NetworkStatusService.wifiEnabled)
                        }

                        QuickToggle {
                            width: 75
                            height: 62
                            label: "Bluetooth"
                            accessibleName: "Bluetooth"
                            iconSource: root.iconsPath + "no-bluetooth.svg"
                            activeIconSource: root.iconsPath + "bluetooth.svg"
                            active: NetworkStatusService.btEnabled
                            accentColor: Theme.secondary
                            onClicked: NetworkStatusService.setBluetoothEnabled(!NetworkStatusService.btEnabled)
                        }

                        QuickToggle {
                            width: 75
                            height: 62
                            label: "Night"
                            accessibleName: "Night mode"
                            iconSource: root.iconsPath + "night.svg"
                            active: NetworkStatusService.nightMode
                            accentColor: Theme.tertiary
                            showDetails: true
                            onClicked: NetworkStatusService.setNightMode(!NetworkStatusService.nightMode)
                            onDetailsClicked: root.page = 2
                        }

                        QuickToggle {
                            width: 75
                            height: 62
                            label: "DND"
                            accessibleName: "Do not disturb"
                            iconSource: root.iconsPath + "notifications.svg"
                            activeIconSource: root.iconsPath + "no-notification.svg"
                            active: NetworkStatusService.dndMode
                            accentColor: Theme.secondary
                            onClicked: NetworkStatusService.setDndMode(!NetworkStatusService.dndMode)
                        }

                        QuickToggle {
                            width: 75
                            height: 62
                            label: "Caffeine"
                            accessibleName: "Caffeine"
                            iconSource: root.iconsPath + "coffee.svg"
                            active: CaffeineService.enabled
                            accentColor: Theme.primary
                            showDetails: true
                            onClicked: CaffeineService.toggle()
                            onDetailsClicked: root.page = 1
                        }

                        QuickToggle {
                            width: 75
                            height: 62
                            label: "Airplane"
                            accessibleName: "Airplane mode"
                            iconSource: root.iconsPath + "airplane.svg"
                            active: NetworkStatusService.airplaneMode
                            accentColor: Theme.err
                            onClicked: NetworkStatusService.setAirplaneMode(!NetworkStatusService.airplaneMode)
                        }
                    }
                }

                Item {
                    id: caffeinePageItem
                    width: pagesHost.width
                    height: pagesHost.height

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Item {
                                Layout.preferredWidth: 18
                                Layout.preferredHeight: 18

                                SvgIcon {
                                    anchors.centerIn: parent
                                    source: root.iconsPath + "chevron-right.svg"
                                    size: 10
                                    tint: Theme.inkSurfVar
                                    rotation: 180
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.page = 0
                                }
                            }

                            AppText {
                                Layout.fillWidth: true
                                text: "Caffeine"
                                color: Theme.inkSurf
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                        }

                        AppText {
                            Layout.fillWidth: true
                            text: "Prevent idle suspend and screen off"
                            color: Theme.inkSurfVar
                            font.pixelSize: 10
                            opacity: 0.7
                            wrapMode: Text.WordWrap
                        }

                        CaffeineModeRow {
                            Layout.fillWidth: true
                            title: "No lock"
                            description: "Stay fully awake"
                            checked: CaffeineService.fullMode
                            onToggled: CaffeineService.setMode(
                                checked ? CaffeineService.off : CaffeineService.full)
                        }

                        CaffeineModeRow {
                            Layout.fillWidth: true
                            title: "Lock allowed"
                            description: "Lock, stay awake"
                            checked: CaffeineService.lockMode
                            onToggled: CaffeineService.setMode(
                                checked ? CaffeineService.off : CaffeineService.lockOnly)
                        }

                        Item { Layout.fillHeight: true }
                    }
                }

                Item {
                    id: nightPageItem
                    width: pagesHost.width
                    height: pagesHost.height

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Item {
                                Layout.preferredWidth: 18
                                Layout.preferredHeight: 18

                                SvgIcon {
                                    anchors.centerIn: parent
                                    source: root.iconsPath + "chevron-right.svg"
                                    size: 10
                                    tint: Theme.inkSurfVar
                                    rotation: 180
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.page = 0
                                }
                            }

                            AppText {
                                Layout.fillWidth: true
                                text: "Night"
                                color: Theme.inkSurf
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                        }

                        AppText {
                            Layout.fillWidth: true
                            text: "Warm filter intensity"
                            color: Theme.inkSurfVar
                            font.pixelSize: 10
                            opacity: 0.7
                            wrapMode: Text.WordWrap
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4

                                AppText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: Math.round(NetworkStatusService.nightLevel) + "%"
                                    color: Theme.tertiary
                                    font.pixelSize: 20
                                    font.weight: Font.DemiBold
                                }

                                VerticalLevelSlider {
                                    Layout.alignment: Qt.AlignHCenter
                                    Layout.preferredWidth: 28
                                    Layout.preferredHeight: 140
                                    value: NetworkStatusService.nightLevel
                                    accentColor: Theme.tertiary
                                    onMoved: NetworkStatusService.setNightLevel(value)
                                }

                                AppText {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: NetworkStatusService.nightTemp + " K"
                                    color: Theme.inkSurfVar
                                    font.pixelSize: 9
                                    opacity: 0.65
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

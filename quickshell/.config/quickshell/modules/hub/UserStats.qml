import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../../core"
import "../../services"
import "../../components"

// Tarjeta A compacta: perfil + resumen de sistema (fastfetch esencial).
Rectangle {
    id: root

    implicitWidth: 249
    implicitHeight: 168
    radius: 12
    color: Theme.surfaceFillPanel(Theme.glassAccentSystem)
    border.width: Theme.containerBorderWidth
    border.color: Theme.surfaceContainerBorderPanel(Theme.glassAccentSystem)

    SurfaceHighlight { cornerRadius: parent.radius }

    readonly property string iconsPath: AppPaths.iconsDir
    readonly property string displayName: SystemInfoService.user !== ""
        ? SystemInfoService.user : "user"
    readonly property string osName: {
        var value = SystemInfoService.distro
        value = value.replace(/\s*\([^)]*\)\s*$/, "")
        return value !== "" ? value : "Linux"
    }
    readonly property string uptime: SystemInfoService.uptime !== ""
        ? SystemInfoService.uptime : "—"
    readonly property string osAge: SystemInfoService.osAge !== ""
        ? SystemInfoService.osAge : "—"

    readonly property var metrics: [
        { label: "Uptime", value: root.uptime, icon: "simple-clock.svg" },
        { label: "OS age", value: root.osAge, icon: "calendar.svg" },
        { label: "OS", value: root.osName, icon: "fedora.svg" }
    ]

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 4

        SectionTitle {
            Layout.alignment: Qt.AlignHCenter
            icon: "widgets.svg"
            label: "System"
            iconSize: 13
            fontSize: 12
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            ColumnLayout {
                Layout.preferredWidth: 88
                Layout.alignment: Qt.AlignVCenter
                spacing: 4

                AppText {
                    Layout.fillWidth: true
                    text: root.displayName
                    color: Theme.inkSurf
                    font.pixelSize: 16
                    font.weight: Font.Bold
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }

                Item {
                    Layout.alignment: Qt.AlignHCenter
                    width: 84
                    height: 84

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: Theme.surfaceVariant
                    }

                    Image {
                        id: avatar
                        anchors.fill: parent
                        source: SystemInfoService.avatarSource
                        sourceSize.width: 168
                        sourceSize.height: 168
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: avatar.width
                                height: avatar.height
                                radius: width / 2
                            }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.alpha(Theme.primary, 0.55)
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                Repeater {
                    model: root.metrics

                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: 6

                        SvgIcon {
                            source: root.iconsPath + modelData.icon
                            size: 12
                            tint: Theme.softPrimary
                            Layout.alignment: Qt.AlignTop
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            AppText {
                                text: modelData.label
                                color: Theme.inkSurfVar
                                opacity: 0.82
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }

                            AppText {
                                Layout.fillWidth: true
                                text: modelData.value
                                color: Theme.inkSurf
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }
        }
    }
    SvgIcon {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 5
        anchors.rightMargin: 8
        source: root.iconsPath + "pin.svg"
        size: 20
        tint: Theme.glassAccentSystem
        opacity: 0.72
        z: 3
    }

}

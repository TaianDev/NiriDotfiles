import QtQuick
import QtQuick.Layouts
import "../../core"
import "../../services"
import "../../components"
import "."

// Home: System con sliders debajo, Privacy vertical y Quick settings a la derecha.
// La música vive en su menú independiente desde la píldora de la barra.
Item {
    id: root

    implicitWidth: 688
    implicitHeight: 306

    RowLayout {
        anchors.fill: parent
        spacing: 10

        ColumnLayout {
            Layout.preferredWidth: 288
            Layout.fillHeight: true
            spacing: 10

            UserStats {
                Layout.fillWidth: true
                Layout.fillHeight: true
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 128

                Column {
                    anchors.centerIn: parent
                    spacing: 8

                    M3LevelSlider {
                        width: 260
                        height: 30
                        iconSource: AppPaths.iconsDir + "brightness.svg"
                        accentColor: Theme.tertiary
                        value: NetworkStatusService.sysBright
                        onMoved: value => NetworkStatusService.setBrightness(value)
                    }

                    M3LevelSlider {
                        width: 260
                        height: 30
                        iconSource: AppPaths.iconsDir + "volume.svg"
                        mutedIconSource: AppPaths.iconsDir + "no-volume.svg"
                        accentColor: Theme.primary
                        value: AudioService.volume
                        muted: AudioService.muted
                        canMute: true
                        onMoved: value => AudioService.setVolume(value)
                        onToggleMuteClicked: AudioService.toggleMute()
                    }

                    M3LevelSlider {
                        width: 260
                        height: 30
                        iconSource: AppPaths.iconsDir + "mic.svg"
                        mutedIconSource: AppPaths.iconsDir + "no-mic.svg"
                        accentColor: Theme.secondary
                        value: AudioService.micVolume
                        muted: AudioService.micMuted
                        canMute: true
                        onMoved: value => AudioService.setMicVolume(value)
                        onToggleMuteClicked: AudioService.toggleMicMute()
                    }
                }
            }
        }

        PrivacyModule {
            Layout.preferredWidth: 196
            Layout.fillHeight: true
        }

        QuickSettings {
            Layout.preferredWidth: 184
            Layout.fillHeight: true
        }
    }
}

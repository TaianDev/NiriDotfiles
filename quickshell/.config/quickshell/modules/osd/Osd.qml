import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Wayland
import "../../core"
import "../../services"
import "../../components"
import "."

// OSD flotante sólido con slider grueso.
// La ventana queda mapeada y la tarjeta mantiene tamaño fijo para evitar flicker.
PanelWindow {
    id: osd

    required property var modelData
    property string defaultArtPath: Qt.resolvedUrl("../../assets/music-disc.jpg")

    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    margins.top: 18
    implicitHeight: 100
    color: "transparent"
    exclusiveZone: 0
    surfaceFormat.opaque: false
    WlrLayershell.namespace: "flare_osd_" + (screen ? screen.name : "none")
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { }

    readonly property bool onActiveScreen: NiriData.activeOutput === ""
        || NiriData.activeOutput === osd.screen.name
    visible: osd.onActiveScreen

    // Punto de partida del slide: completamente por encima del borde.
    readonly property real cardHiddenY: -90

    // Fondo y borde de píldora: el OSD sigue el estilo de la barra.
    readonly property color cardColor: Theme.barPillBackgroundColor()

    Connections {
        target: OsdService
        function onActiveChanged() {
            if (OsdService.active) {
                exitAnim.stop()
                if (card.opacity < 0.01) {
                    card.y = osd.cardHiddenY
                    card.opacity = 0
                    enterAnim.restart()
                } else {
                    enterAnim.stop()
                    resumeAnim.restart()
                }
            } else {
                enterAnim.stop()
                resumeAnim.stop()
                exitAnim.restart()
            }
        }
    }

    Item {
        id: card
        width: 340
        height: 80
        anchors.horizontalCenter: parent.horizontalCenter
        y: osd.cardHiddenY
        opacity: 0

        // Entrada: slide desde arriba con rebote suave.
        ParallelAnimation {
            id: enterAnim
            NumberAnimation {
                target: card; property: "y"
                to: 0
                duration: 380
                easing.type: Easing.OutBack
                easing.overshoot: 1.2
            }
            NumberAnimation {
                target: card; property: "opacity"
                to: 1
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

        // Reaparición mientras aún es visible: recupera sin repetir el slide.
        ParallelAnimation {
            id: resumeAnim
            NumberAnimation {
                target: card; property: "y"
                to: 0
                duration: 120
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: card; property: "opacity"
                to: 1
                duration: 120
                easing.type: Easing.OutCubic
            }
        }

        // Salida: solo fade; la tarjeta no se desplaza.
        NumberAnimation {
            id: exitAnim
            target: card; property: "opacity"
            to: 0
            duration: 160
            easing.type: Easing.InCubic
            onFinished: card.y = osd.cardHiddenY
        }

        Rectangle {
            anchors.fill: parent
            radius: 16
            color: osd.cardColor
            border.width: Theme.barPillBorderWidth
            border.color: Theme.barPillBorderColor()
        }

        Item {
            anchors.fill: parent
            anchors.margins: 12

            // ── Volumen / brillo / micrófono ──
            Item {
                id: levelContent
                anchors.fill: parent
                opacity: OsdService.kind === "media" ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                readonly property color accent: OsdService.kind === "brightness"
                    ? Theme.tertiary
                    : OsdService.kind === "mic" ? Theme.secondary : Theme.primary
                readonly property string label: OsdService.kind === "brightness"
                    ? "Brightness" : OsdService.kind === "mic" ? "Microphone" : "Volume"
                readonly property string icon: OsdService.kind === "brightness"
                    ? "brightness.svg"
                    : OsdService.kind === "mic"
                        ? (OsdService.muted ? "no-mic.svg" : "mic.svg")
                        : (OsdService.muted ? "no-volume.svg" : "volume.svg")

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 5

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        AppText {
                            text: levelContent.label
                            color: Theme.inkSurfVar
                            font.pixelSize: 11
                        }

                        Item { Layout.fillWidth: true }

                        AppText {
                            text: OsdService.muted
                                ? "Muted"
                                : Math.round(OsdService.level) + "%"
                            color: Theme.inkSurf
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                    }

                    OsdLevelSlider {
                        Layout.alignment: Qt.AlignHCenter
                        width: 260
                        height: 30
                        value: OsdService.level
                        muted: OsdService.muted
                        accentColor: levelContent.accent
                        iconSource: AppPaths.iconsDir + levelContent.icon
                        mutedIconSource: AppPaths.iconsDir
                            + (OsdService.kind === "mic" ? "no-mic.svg" : "no-volume.svg")
                    }
                }
            }

            // ── Multimedia ──
            Item {
                id: mediaContent
                anchors.fill: parent
                opacity: OsdService.kind === "media" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                RowLayout {
                    anchors.fill: parent
                    spacing: 10

                    Item {
                        width: 48
                        height: 48

                        Image {
                            id: art
                            anchors.fill: parent
                            source: OsdService.artUrl !== "" ? OsdService.artUrl : osd.defaultArtPath
                            sourceSize.width: 96
                            sourceSize.height: 96
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                            layer.enabled: true
                            layer.effect: OpacityMask {
                                maskSource: Rectangle {
                                    width: art.width
                                    height: art.height
                                    radius: 10
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        AppText {
                            Layout.fillWidth: true
                            text: OsdService.title
                            color: Theme.inkSurf
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }

                        AppText {
                            Layout.fillWidth: true
                            text: OsdService.artist
                            color: Theme.inkSurfVar
                            font.pixelSize: 11
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            visible: text !== ""
                        }
                    }

                    SvgIcon {
                        Layout.alignment: Qt.AlignVCenter
                        source: AppPaths.iconsDir
                            + (OsdService.playing ? "pause.svg" : "play.svg")
                        size: 20
                        tint: Theme.softPrimary
                    }
                }
            }
        }
    }
}

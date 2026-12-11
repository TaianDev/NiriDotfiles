import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell.Services.Mpris
import "../../core"
import "../../services"
import "../../utils"
import "../../components"

// Tarjeta "now playing" compacta: portada a la izquierda, información centrada,
// controles, píldora de reproductores y un cava de fondo que no ocupa altura.
Rectangle {
    id: root

    property var player: null
    property string artUrl: ""
    property string defaultArtPath: Qt.resolvedUrl("../../assets/music-disc.jpg")

    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string album: player?.trackAlbum ?? ""
    readonly property string subtitle: [root.artist, root.album]
        .filter(function (part) { return part !== "" }).join(" · ")

    readonly property bool playing: player?.isPlaying ?? false
    readonly property bool positionSupported: player?.positionSupported ?? false
    readonly property real positionSecs: player?.position ?? 0
    readonly property real lengthSecs: player?.length ?? 0
    readonly property bool lengthValid: player?.lengthSupported ?? false
    readonly property bool seekable: player?.canSeek ?? false
    readonly property bool showSeek: player !== null && lengthValid &&
        positionSupported && seekable
    readonly property real progress: root.showSeek && root.lengthSecs > 0
        ? Math.min(1, root.positionSecs / root.lengthSecs) : 0

    readonly property bool canPrev: player?.canGoPrevious ?? false
    readonly property bool canNext: player?.canGoNext ?? false
    readonly property bool canToggle: player?.canTogglePlaying ?? false
    readonly property bool canControl: player?.canControl ?? false

    readonly property bool shuffleSupported: player?.shuffleSupported ?? false
    readonly property bool shuffleOn: player?.shuffle ?? false
    readonly property bool loopSupported: player?.loopSupported ?? false
    readonly property int loopState: player?.loopState ?? MprisLoopState.None
    readonly property string loopIcon: root.loopState === MprisLoopState.Playlist
        ? "repeat-all.svg"
        : (root.loopState === MprisLoopState.Track
            ? "repeat-once.svg"
            : "repeat-none.svg")

    readonly property real coverSize: Math.max(100, Math.min(root.height - 36, 128))

    // Slide entre reproductores.
    property int _lastPlayerIndex: MediaService.activePlayerIndex
    property real contentShift: 0
    property real contentFade: 1

    Connections {
        target: MediaService

        function onActivePlayerIndexChanged() {
            var next = MediaService.activePlayerIndex
            var direction = next > root._lastPlayerIndex ? 1 : -1
            root._lastPlayerIndex = next
            root.contentShift = direction * 26
            root.contentFade = 0.2
            slideBack.restart()
        }
    }

    ParallelAnimation {
        id: slideBack
        NumberAnimation {
            target: root
            property: "contentShift"
            to: 0
            duration: 220
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "contentFade"
            to: 1
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    function toggleShuffle() {
        if (!root.player || !root.canControl || !root.shuffleSupported)
            return
        root.player.shuffle = !root.player.shuffle
    }

    function cycleLoop() {
        if (!root.player || !root.canControl || !root.loopSupported)
            return
        if (root.player.loopState === MprisLoopState.None)
            root.player.loopState = MprisLoopState.Playlist
        else if (root.player.loopState === MprisLoopState.Playlist)
            root.player.loopState = MprisLoopState.Track
        else
            root.player.loopState = MprisLoopState.None
    }

    implicitWidth: 396
    implicitHeight: 168
    radius: 16
    clip: true
    color: Theme.alpha(Theme.surface, 0.35)
    border.width: 1
    border.color: Theme.glassBorderFor(Theme.glassAccentMedia)

    // La máscara envuelve toda la tarjeta para que el cava también respete las
    // esquinas redondeadas.
    layer.enabled: true
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width: root.width
            height: root.height
            radius: root.radius
        }
    }

    // Fondo difuminado de la portada.
    Item {
        id: backdropHost
        anchors.fill: parent

        Image {
            id: backdrop
            anchors.fill: parent
            source: root.artUrl !== "" ? root.artUrl : root.defaultArtPath
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            scale: 1.14
            opacity: 0.95
            layer.enabled: true
            layer.effect: FastBlur { radius: 64 }
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.alpha(Theme.background, 0.34) }
                GradientStop { position: 1.0; color: Theme.alpha(Theme.background, 0.80) }
            }
        }
    }

    GlassHighlight {
        cornerRadius: root.radius
        tint: Theme.glassAccentMedia
    }

    // Cava de fondo: no reserva espacio, se dibuja debajo del contenido y por
    // encima del blur.
    PlainCava {
        id: visualizer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 70
        opacity: 0.42
        active: root.visible && root.playing
        barColor: Theme.primary
        barCount: 32
    }

    Item {
        anchors.fill: parent
        anchors.margins: 10

        Item {
            id: slideHost
            anchors.fill: parent
            x: root.contentShift
            opacity: root.contentFade

            RowLayout {
                anchors.fill: parent
                spacing: 10

            // ── Portada nítida ──
            Item {
                id: coverItem
                Layout.preferredWidth: root.coverSize
                Layout.preferredHeight: root.coverSize
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    anchors.fill: parent
                    radius: 14
                    color: Theme.alpha(Theme.outline, 0.12)
                    border.width: 1
                    border.color: Theme.glassBorderFor(Theme.glassAccentMedia)
                }

                Image {
                    anchors.fill: parent
                    source: root.artUrl !== "" ? root.artUrl : root.defaultArtPath
                    sourceSize: Qt.size(Math.ceil(root.coverSize * 2), Math.ceil(root.coverSize * 2))
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                }

                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: coverItem.width
                        height: coverItem.height
                        radius: 14
                    }
                }
            }

            // ── Información y controles ──
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 5

                AppText {
                    Layout.fillWidth: true
                    text: root.title !== "" ? root.title : "Nothing playing"
                    color: Theme.inkSurf
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                AppText {
                    Layout.fillWidth: true
                    text: root.player !== null
                        ? (root.subtitle !== "" ? root.subtitle : "Unknown artist")
                        : "No active player"
                    color: Theme.inkSurfVar
                    font.pixelSize: 11
                    opacity: 0.86
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                PlayerRow {
                    Layout.alignment: Qt.AlignHCenter
                    playerList: MediaService.players
                    activeIndex: MediaService.activePlayerIndex
                    iconsPath: AppPaths.iconsDir
                    onPlayerChanged: (index, direction) => MediaService.activePlayerIndex = index
                }

                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 7

                    MusicSvgButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 20
                        iconPath: AppPaths.iconsDir + "shuffle-off.svg"
                        iconColor: Theme.inkSurfVar
                        toggled: root.shuffleOn
                        btnEnabled: root.shuffleSupported && root.canControl
                        onClicked: root.toggleShuffle()
                    }

                    MusicSvgButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 22
                        iconPath: AppPaths.iconsDir + "rewind.svg"
                        iconColor: Theme.inkSurf
                        btnEnabled: root.canPrev
                        onClicked: if (root.player) root.player.previous()
                    }

                    MusicSvgButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 32
                        kind: "fab"
                        iconPath: AppPaths.iconsDir + (root.playing ? "pause.svg" : "play.svg")
                        btnEnabled: root.canToggle
                        onClicked: if (root.player) root.player.togglePlaying()
                    }

                    MusicSvgButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 22
                        iconPath: AppPaths.iconsDir + "rewind.svg"
                        iconRot: 180
                        iconColor: Theme.inkSurf
                        btnEnabled: root.canNext
                        onClicked: if (root.player) root.player.next()
                    }

                    MusicSvgButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 20
                        iconPath: AppPaths.iconsDir + root.loopIcon
                        iconColor: Theme.inkSurfVar
                        toggled: root.loopState !== MprisLoopState.None
                        btnEnabled: root.loopSupported && root.canControl
                        onClicked: root.cycleLoop()
                    }
                }

                SeekBar {
                    Layout.fillWidth: true
                    Layout.topMargin: 1
                    visible: root.showSeek
                    player: root.player
                    playing: root.playing
                    progress: root.progress
                    positionSecs: root.positionSecs
                    lengthSecs: root.lengthSecs
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: !root.showSeek && root.lengthSecs > 0

                    Item { Layout.fillWidth: true }

                    AppText {
                        text: TimeUtils.formatMMSS(root.lengthSecs)
                        color: Theme.inkSurfVar
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        opacity: 0.8
                    }
                }
            }
        }
    }
    }

    Timer {
        running: root.visible && root.playing && root.positionSupported
        interval: 250
        repeat: true
        onTriggered: if (root.player) root.player.positionChanged()
    }
}

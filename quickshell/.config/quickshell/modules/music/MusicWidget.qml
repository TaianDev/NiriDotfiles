import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Services.Mpris
import "../../core"
import "../../services"
import "../../components"

PillBase {
    id: root

    property int capsuleHeight: 28
    property int buttonSize:    20
    property string iconsPath: Qt.resolvedUrl("../../assets/icons/")

    implicitHeight: capsuleHeight
    implicitWidth: pillRow.implicitWidth + 24

    // ── Players (índice activo compartido con el hub) ──
    readonly property int activePlayerIndex: MediaService.activePlayerIndex
    property var playerList: Mpris.players.values

    readonly property var    player:      MediaService.activePlayer
    readonly property string trackTitle:  player?.trackTitle  ?? ""
    readonly property string trackArtist: player?.trackArtist ?? ""
    readonly property bool   playing:     player?.isPlaying   ?? false

    // ── Título de la píldora: "artista — canción" ──
    readonly property string pillTitle: {
        if (root.player === null)
            return "No music :("
        const t = root.trackTitle
        const a = root.trackArtist
        if (a !== "" && t !== "")
            return a + " \u2014 " + t
        if (t !== "")
            return t
        if (a !== "")
            return a
        return "Unknown"
    }

    readonly property int titleHardMax: 150
    // Width the bar gives to the title so the left group matches the right one.
    // -1 means "size to the text" (standalone use).
    property int availableTitleWidth: -1

    TextMetrics {
        id: titleMetrics
        text: root.pillTitle
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    // Ancho del título: el que imponga la barra o, si no, el del texto con tope.
    readonly property int titleMaxWidth: root.availableTitleWidth > 0
        ? root.availableTitleWidth
        : Math.min(root.titleHardMax, Math.max(40, Math.ceil(titleMetrics.advanceWidth) + 2))

    property bool isOpened: false

    function togglePopup() {
        if (root.isOpened) {
            root.isOpened = false
            return
        }
        PopupManager.openExclusive(PopupManager.musicId)
        root.isOpened = true
    }

    onIsOpenedChanged: {
        if (!root.isOpened)
            PopupManager.notifyClosed(PopupManager.musicId)
    }

    Connections {
        target: PopupManager
        function onCloseRequested(id) {
            if (id === PopupManager.musicId)
                root.isOpened = false
        }
    }

    property string defaultArtPath: Qt.resolvedUrl("../../assets/music-disc.jpg")

    content: RowLayout {
        id: pillRow
        spacing: 8
        opacity: 1
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Rectangle {
            width: 20; height: 20; radius: 10
            color: "transparent"
            clip: true
            visible: SettingsService.musicArtwork
            Image {
                anchors.fill: parent
                source: MediaService.stableArtUrl !== ""
                    ? MediaService.stableArtUrl
                    : root.defaultArtPath
                sourceSize: Qt.size(40, 40)
                fillMode: Image.PreserveAspectCrop
                cache: true; asynchronous: true
                opacity: root.player !== null ? 1.0 : 0.35
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: Rectangle { width: 20; height: 20; radius: 10 }
            }
        }

        // Título de la canción actual (marquesina si no cabe).
        Item {
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: titleScroll.width
            Layout.preferredHeight: titleScroll.height
            opacity: root.player !== null ? 1 : 0.45
            Behavior on opacity { NumberAnimation { duration: 200 } }

            ScrollingText {
                id: titleScroll
                text: root.pillTitle
                maxWidth: root.titleMaxWidth
                fontSize: 11
                color: Theme.inkSurf
                scrollSpeed: SettingsService.marqueeSpeed
                centerWhenFits: true
            }
        }
    }

    // Cava de fondo de la píldora: visible siempre; en Material se dibuja
    // encima del fondo plano y debajo del contenido.
    CavaBackdrop {
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        width: Math.max(0, root.width - 28)
        radius: root.capsuleHeight / 2
        shown: SettingsService.musicCava && root.player !== null
        animating: root.playing
        z: Theme.glassMode ? -1 : 0.5
    }

    TapHandler {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onTapped: root.togglePopup()
    }

    WheelHandler {
        onWheel: event => {
            if (!root.player) return
            const d = event.angleDelta.y / 120 * 0.05
            root.player.volume = Math.max(0, Math.min(1, (root.player.volume ?? 0) + d))
        }
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    }
}

import QtQuick
import "../../services"

// Pestaña Media: la tarjeta completa llena el área del menú.
Item {
    id: root

    readonly property var player: MediaService.activePlayer

    NowPlayingCard {
        anchors.fill: parent
        visible: root.visible
        player: root.player
        artUrl: MediaService.stableArtUrl
    }
}

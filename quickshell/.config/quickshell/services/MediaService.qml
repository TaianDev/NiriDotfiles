pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// MediaService — reproductor MPRIS activo compartido entre la barra y el hub.
// Así el selector del hub y la píldora de música quedan sincronizados.
Item {
    id: root
    visible: false

    property int activePlayerIndex: 0

    readonly property var players: Mpris.players.values
    readonly property var activePlayer: players.length > 0
        ? players[Math.max(0, Math.min(root.activePlayerIndex, players.length - 1))]
        : null

    // ── Shared artwork cache ──────────────────────────────────────────────
    // Some MPRIS players clear trackArtUrl while paused or between tracks; keep
    // the last non-empty URL per player so the bar pill and the Music menu do
    // not blink to the placeholder.
    property var artCache: ({})

    readonly property string activePkey: activePlayer?.playerName
        ?? activePlayer?.identity ?? "unknown"
    readonly property string activeArtUrl: activePlayer?.trackArtUrl ?? ""
    readonly property string stableArtUrl: artCache[activePkey] ?? activeArtUrl

    Repeater {
        model: root.players

        Item {
            required property var modelData
            readonly property string pkey: modelData.playerName
                ?? modelData.identity ?? "unknown"
            readonly property string watchedArtUrl: modelData.trackArtUrl ?? ""

            function cacheArt(url) {
                if (url === "")
                    return
                var updated = Object.assign({}, root.artCache)
                updated[pkey] = url
                root.artCache = updated
            }

            onWatchedArtUrlChanged: cacheArt(watchedArtUrl)
            Component.onCompleted: cacheArt(watchedArtUrl)
        }
    }

    onPlayersChanged: {
        if (root.activePlayerIndex >= root.players.length)
            root.activePlayerIndex = Math.max(0, root.players.length - 1)
    }

    function count() { return root.players.length }

    function cycle(delta) {
        const n = root.players.length
        if (n <= 1)
            return
        root.activePlayerIndex = (root.activePlayerIndex + delta + n) % n
    }
}

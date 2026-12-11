pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "."

// OsdService — estado compartido del OSD de volumen, brillo y multimedia.
Item {
    id: root
    visible: false

    property bool active: false
    property string kind: "volume"
    property real level: 0
    property bool muted: false
    property string title: ""
    property string artist: ""
    property string artUrl: ""
    property bool playing: false

    Timer {
        id: hideTimer
        interval: 1400
        repeat: false
        onTriggered: root.active = false
    }

    function showVolumeValue(value, isMuted) {
        root.kind = "volume"
        root.level = Math.max(0, Math.min(100, Number(value ?? 0)))
        root.muted = isMuted
        root.active = true
        hideTimer.restart()
    }

    function showMicValue(value, isMuted) {
        root.kind = "mic"
        root.level = Math.max(0, Math.min(100, Number(value ?? 0)))
        root.muted = isMuted
        root.active = true
        hideTimer.restart()
    }

    function showBrightness(value) {
        root.kind = "brightness"
        root.level = Math.max(0, Math.min(100, Number(value ?? 0)))
        root.muted = false
        root.active = true
        hideTimer.restart()
    }

    function updateMedia() {
        const player = MediaService.activePlayer
        root.title = player
            ? ((player.trackTitle ?? "") !== "" ? player.trackTitle : "Unknown title")
            : "No active player"
        root.artist = player
            ? [player.trackArtist ?? "", player.trackAlbum ?? ""]
                .filter(part => part !== "").join(" · ")
            : ""
        root.artUrl = player ? MediaService.stableArtUrl : ""
        root.playing = player?.isPlaying ?? false
    }

    function showMedia() {
        root.kind = "media"
        root.updateMedia()
        root.active = true
        hideTimer.restart()
    }

    function runVolume(args, mic) {
        volumeAction.args = args
        volumeAction.mic = mic
        volumeAction.running = false
        volumeAction.running = true
    }

    function volumeUp() {
        root.runVolume(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%+"], false)
    }

    function volumeDown() {
        root.runVolume(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-"], false)
    }

    function volumeMute() {
        root.runVolume(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"], false)
    }

    function micMute() {
        root.runVolume(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"], true)
    }

    function setBrightness(action) {
        brightnessSet.action = action
        brightnessSet.running = false
        brightnessSet.running = true
    }

    function brightnessUp() { root.setBrightness("5%+") }
    function brightnessDown() { root.setBrightness("5%-") }

    function mediaPlayPause() {
        const player = MediaService.activePlayer
        if (player && player.canTogglePlaying)
            player.togglePlaying()
        root.showMedia()
    }

    function mediaNext() {
        const player = MediaService.activePlayer
        if (player)
            player.next()
        root.showMedia()
    }

    function mediaPrevious() {
        const player = MediaService.activePlayer
        if (player)
            player.previous()
        root.showMedia()
    }

    Connections {
        target: MediaService
        function onActivePlayerChanged() {
            if (root.active && root.kind === "media")
                root.updateMedia()
        }
        function onStableArtUrlChanged() {
            if (root.active && root.kind === "media")
                root.artUrl = MediaService.stableArtUrl
        }
    }

    Connections {
        target: MediaService.activePlayer
        function onTrackTitleChanged() {
            if (root.active && root.kind === "media")
                root.updateMedia()
        }
        function onTrackArtistChanged() {
            if (root.active && root.kind === "media")
                root.updateMedia()
        }
        function onTrackAlbumChanged() {
            if (root.active && root.kind === "media")
                root.updateMedia()
        }
        function onIsPlayingChanged() {
            if (root.active && root.kind === "media")
                root.playing = MediaService.activePlayer?.isPlaying ?? false
        }
    }

    Process {
        id: volumeAction
        property var args: ["true"]
        property bool mic: false
        command: args
        onExited: (code) => {
            if (code !== 0)
                return
            if (mic) {
                micRead.running = false
                micRead.running = true
            } else {
                volumeRead.running = false
                volumeRead.running = true
            }
        }
    }

    Process {
        id: volumeRead
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const text = this.text.trim()
                const match = text.match(/Volume:\s*([0-9.]+)/)
                if (!match)
                    return
                root.showVolumeValue(Number(match[1]) * 100, text.indexOf("MUTED") >= 0)
            }
        }
    }

    Process {
        id: micRead
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const text = this.text.trim()
                const match = text.match(/Volume:\s*([0-9.]+)/)
                if (!match)
                    return
                root.showMicValue(Number(match[1]) * 100, text.indexOf("MUTED") >= 0)
            }
        }
    }

    Process {
        id: brightnessSet
        property string action: "5%+"
        command: ["brightnessctl", "set", action]
        onExited: (code) => {
            brightnessRead.running = false
            brightnessRead.running = true
        }
    }

    Process {
        id: brightnessRead
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const parts = this.text.trim().split(",")
                const pct = parseInt(parts[3], 10)
                if (!isNaN(pct))
                    root.showBrightness(pct)
            }
        }
    }

    IpcHandler {
        target: "osd"

        function volumeUp(): void { root.volumeUp() }
        function volumeDown(): void { root.volumeDown() }
        function volumeMute(): void { root.volumeMute() }
        function micMute(): void { root.micMute() }
        function brightnessUp(): void { root.brightnessUp() }
        function brightnessDown(): void { root.brightnessDown() }
        function mediaPlayPause(): void { root.mediaPlayPause() }
        function mediaNext(): void { root.mediaNext() }
        function mediaPrevious(): void { root.mediaPrevious() }
        function showMedia(): void { root.showMedia() }
        function hide(): void { root.active = false }
    }
}

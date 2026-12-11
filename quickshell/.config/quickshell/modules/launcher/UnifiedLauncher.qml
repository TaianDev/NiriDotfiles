import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../core"
import "../../services"
import "../../utils"
import "../../components"
import "../../components/shell"
import "../theme"

PanelWindow {
    id: launcher
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusiveZone: 0
    surfaceFormat.opaque: false
    WlrLayershell.namespace: "flare_launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: LauncherService.isOpened ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property int mode: LauncherService.mode
    readonly property bool isOpened: LauncherService.isOpened
    // Modes instantiated on first access; Apps (0) and Clipboard (3) are eager.
    property int loadedModes: (1 << LauncherService.modeApps)
        | (1 << LauncherService.modeClipboard)

    // Enter flash tinted with the theme accent (white + primary).
    readonly property color flashColor: Qt.rgba(
        0.3 + 0.7 * Theme.primary.r,
        0.3 + 0.7 * Theme.primary.g,
        0.3 + 0.7 * Theme.primary.b,
        1)

    property string activeWallpaperPath: ""
    property real boxW: mode === LauncherService.modeWallpapers ? 960
        : mode === LauncherService.modeEmoji ? 760 : 660
    property real boxH: mode === LauncherService.modeWallpapers ? 540
        : mode === LauncherService.modeWeb ? 440 : 480

    Behavior on boxW { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    Behavior on boxH { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    visible: isOpened || overlay.exitRunning

    WallpaperService { id: wallpaperService }

    onModeChanged: {
        loadedModes |= (1 << mode)
        if (mode === LauncherService.modeWallpapers)
            ensureWallpaperPath()
    }

    onIsOpenedChanged: {
        if (isOpened) {
            LauncherService.query = ""
            Qt.callLater(() => searchInput.forceActiveFocus())
        }
    }

    function ensureWallpaperPath() {
        if (wallLoader.item && wallLoader.item.currentPath === "" && AppPaths.homeDir !== "")
            wallLoader.item.currentPath = AppPaths.wallpapersPath
    }

    function handleUp() {
        if (mode === LauncherService.modeApps)
            appsView.moveSelection(-1)
        else if (mode === LauncherService.modeWeb)
            webLoader.item.moveSelection(-1)
        else if (mode === LauncherService.modeClipboard)
            clipboardView.moveSelection(-1)
        else if (mode === LauncherService.modeEmoji)
            emojiLoader.item.moveVertical(-1)
    }

    function handleDown() {
        if (mode === LauncherService.modeApps)
            appsView.moveSelection(1)
        else if (mode === LauncherService.modeWeb)
            webLoader.item.moveSelection(1)
        else if (mode === LauncherService.modeClipboard)
            clipboardView.moveSelection(1)
        else if (mode === LauncherService.modeEmoji)
            emojiLoader.item.moveVertical(1)
    }

    function handleHorizontal(delta) {
        if (mode === LauncherService.modeEmoji)
            emojiLoader.item.moveHorizontal(delta)
    }

    function handleEnter(inTerminal) {
        if (mode === LauncherService.modeApps)
            appsView.activateCurrent(inTerminal)
        else if (mode === LauncherService.modeWallpapers)
            wallLoader.item.applySelected()
        else if (mode === LauncherService.modeClipboard)
            clipboardView.copyCurrent()
        else if (mode === LauncherService.modeEmoji)
            emojiLoader.item.activateCurrent()
        else
            webLoader.item.activateCurrent(inTerminal)
    }

    Connections {
        target: AppPaths
        function onHomeDirChanged() { launcher.ensureWallpaperPath() }
    }

    Connections {
        target: LauncherService
        function onQueryChanged() {
            if (searchInput.text !== LauncherService.query)
                searchInput.text = LauncherService.query
            if (launcher.mode === LauncherService.modeWallpapers && wallLoader.item)
                wallLoader.item.searchText = LauncherService.query
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: LauncherService.close()
    }

    OverlayEnterExit {
        id: overlay
        anchors.fill: parent
        active: launcher.isOpened

        Item {
            id: overlayBox
            anchors.centerIn: parent
            anchors.verticalCenterOffset: overlay.enterOffset
            width: launcher.boxW
            height: launcher.boxH

            Rectangle {
                anchors.fill: parent
                radius: 16
                color: Theme.glassMode ? Theme.surface : Theme.surfaceContainerHigh
                border.width: 1
                border.color: Theme.outlineVariant
                clip: true

                MouseArea {
                    anchors.fill: parent
                    onClicked: {}
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 12

                    SearchBar {
                        id: searchInput
                        Layout.fillWidth: true
                        Layout.preferredHeight: 48
                        accentColor: Theme.glassAccentLauncher
                        iconSource: AppPaths.iconsDir + (launcher.mode === LauncherService.modeWeb
                            ? "globe.svg"
                            : launcher.mode === LauncherService.modeClipboard
                            ? "clipboard-attachment.svg"
                            : launcher.mode === LauncherService.modeEmoji
                            ? "emoji.svg"
                            : "magnifying.svg")
                        placeholderText: launcher.mode === LauncherService.modeApps
                            ? "Search applications..."
                            : launcher.mode === LauncherService.modeWallpapers
                            ? "Search wallpapers..."
                            : launcher.mode === LauncherService.modeClipboard
                            ? "Search clipboard..."
                            : launcher.mode === LauncherService.modeEmoji
                            ? "Search emojis..."
                            : "Search the web with Zen..."
                        onTextEdited: LauncherService.query = text

                        Keys.onShortcutOverride: event => {
                            const wallpaperNav = (event.key === Qt.Key_Left || event.key === Qt.Key_Right)
                                && launcher.mode === LauncherService.modeWallpapers
                            const clipboardDelete = event.key === Qt.Key_Delete
                                && launcher.mode === LauncherService.modeClipboard
                            const emojiNav = (event.key === Qt.Key_Left || event.key === Qt.Key_Right)
                                && launcher.mode === LauncherService.modeEmoji
                                && LauncherService.query === ""
                            if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab
                                || event.key === Qt.Key_Up || event.key === Qt.Key_Down
                                || event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                                || wallpaperNav || emojiNav || clipboardDelete)
                                event.accepted = true
                        }

                        Keys.onPressed: event => {
                            const ctrl = (event.modifiers & Qt.ControlModifier) !== 0

                            if (event.key === Qt.Key_Tab) {
                                LauncherService.cycleMode(1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Backtab) {
                                LauncherService.cycleMode(-1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Up) {
                                launcher.handleUp()
                                event.accepted = true
                            } else if (event.key === Qt.Key_Down) {
                                launcher.handleDown()
                                event.accepted = true
                            } else if (event.key === Qt.Key_Left
                                && (launcher.mode === LauncherService.modeWallpapers
                                    || (launcher.mode === LauncherService.modeEmoji
                                        && LauncherService.query === ""))) {
                                if (launcher.mode === LauncherService.modeWallpapers)
                                    wallLoader.item.selectPrevious()
                                else
                                    launcher.handleHorizontal(-1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Right
                                && (launcher.mode === LauncherService.modeWallpapers
                                    || (launcher.mode === LauncherService.modeEmoji
                                        && LauncherService.query === ""))) {
                                if (launcher.mode === LauncherService.modeWallpapers)
                                    wallLoader.item.selectNext()
                                else
                                    launcher.handleHorizontal(1)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                launcher.handleEnter(ctrl)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Escape) {
                                LauncherService.close()
                                event.accepted = true
                            } else if (ctrl && event.key === Qt.Key_1) {
                                LauncherService.setMode(LauncherService.modeApps)
                                event.accepted = true
                            } else if (ctrl && event.key === Qt.Key_2) {
                                LauncherService.setMode(LauncherService.modeWallpapers)
                                event.accepted = true
                            } else if (ctrl && event.key === Qt.Key_3) {
                                LauncherService.setMode(LauncherService.modeWeb)
                                event.accepted = true
                            } else if (ctrl && event.key === Qt.Key_4) {
                                LauncherService.setMode(LauncherService.modeClipboard)
                                event.accepted = true
                            } else if (ctrl && event.key === Qt.Key_5) {
                                LauncherService.setMode(LauncherService.modeEmoji)
                                event.accepted = true
                            } else if (event.key === Qt.Key_Delete && launcher.mode === LauncherService.modeClipboard) {
                                if (event.modifiers & Qt.ShiftModifier)
                                    clipboardView.clearAll()
                                else
                                    clipboardView.removeCurrent()
                                event.accepted = true
                            }
                        }
                    }

                    LauncherModeBar {
                        currentMode: launcher.mode
                        onModeSelected: mode => LauncherService.setMode(mode)
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        AppsView {
                            id: appsView
                            anchors.fill: parent
                            visible: launcher.mode === LauncherService.modeApps
                            query: LauncherService.query
                            onLaunched: LauncherService.close()
                        }

                        Loader {
                            id: wallLoader
                            anchors.fill: parent
                            active: (launcher.loadedModes & (1 << LauncherService.modeWallpapers)) !== 0
                            sourceComponent: WallpaperGrid {
                                anchors.fill: parent
                                visible: launcher.mode === LauncherService.modeWallpapers
                                embedded: true
                                service: wallpaperService
                                activeWallpaperPath: launcher.activeWallpaperPath
                                iconsPath: AppPaths.iconsDir
                                onWallpaperSelected: path => {
                                    launcher.activeWallpaperPath = path
                                    wallpaperService.apply(path)
                                }
                                onCloseRequested: LauncherService.close()
                            }
                            onItemChanged: launcher.ensureWallpaperPath()
                        }

                        Loader {
                            id: webLoader
                            anchors.fill: parent
                            active: (launcher.loadedModes & (1 << LauncherService.modeWeb)) !== 0
                            sourceComponent: WebView {
                                anchors.fill: parent
                                visible: launcher.mode === LauncherService.modeWeb
                                query: LauncherService.query
                                onLaunched: LauncherService.close()
                            }
                        }

                        ClipboardView {
                            id: clipboardView
                            anchors.fill: parent
                            visible: launcher.mode === LauncherService.modeClipboard
                            query: LauncherService.query
                            onCopied: LauncherService.close()
                        }

                        Loader {
                            id: emojiLoader
                            anchors.fill: parent
                            active: (launcher.loadedModes & (1 << LauncherService.modeEmoji)) !== 0
                            sourceComponent: EmojiView {
                                anchors.fill: parent
                                visible: launcher.mode === LauncherService.modeEmoji
                                query: LauncherService.query
                                onCopied: LauncherService.close()
                            }
                        }
                    }

                    AppText {
                        Layout.fillWidth: true
                        text: launcher.mode === LauncherService.modeApps
                            ? "Up/Down navigate \u00b7 Enter launch \u00b7 Ctrl+Enter terminal \u00b7 Tab mode \u00b7 Esc close"
                            : launcher.mode === LauncherService.modeWallpapers
                            ? "Left/Right browse \u00b7 Enter apply \u00b7 Tab mode \u00b7 Esc close"
                            : launcher.mode === LauncherService.modeClipboard
                            ? "Up/Down navigate \u00b7 Enter copy \u00b7 Del remove \u00b7 Shift+Del clear \u00b7 preview at right \u00b7 Esc close"
                            : launcher.mode === LauncherService.modeEmoji
                            ? "Arrows navigate \u00b7 Enter copy \u00b7 Tab mode \u00b7 Esc close"
                            : "Up/Down navigate \u00b7 Enter open in Zen \u00b7 Ctrl+Enter private \u00b7 Tab mode \u00b7 Esc close"
                        color: Theme.inkSurfVar
                        opacity: 0.5
                        font.pixelSize: 10
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                // Enter-only CRT flash (tinted with the accent).
                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: launcher.flashColor
                    opacity: overlay.flash
                    visible: overlay.flash > 0.001
                    z: 10
                }
            }
        }
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../core"

// SettingsService — persisted user preferences for the Settings hub tab.
// Stored in ~/.config/quickshell/settings.json (same pattern as wallpaper.json).
Item {
    id: root
    visible: false

    // ── General ──
    property bool animations: true
    property string animationSpeed: "normal"      // slow | normal | fast

    // ── Default applications ──
    property string terminal: "kitty"             // kitty | alacritty | foot | wezterm
    property string browser: "zen"                // zen | firefox | chromium | brave
    property string fileManager: "nautilus"       // nautilus | dolphin | thunar

    // ── Notifications ──
    property bool doNotDisturb: false
    property int popupDuration: 7000              // ms; 0 = never
    property int maxPopups: 5

    // ── Weather ──
    property string weatherCity: ""               // empty = automatic
    property bool weatherFahrenheit: false

    // ── Date & time ──
    property bool clock24h: true
    property bool clockSeconds: false
    property string dateFormat: "ddd, dd/MM"      // ddd, dd/MM | dd/MM | MM/dd | ddd, dd MMM
    property int firstDayOfWeek: 1                // Qt day number (1 = Monday)

    // ── Bar modules ──
    property bool barFocusedWindow: true
    property bool barWorkspaces: true
    property bool barMusic: true
    property bool barBattery: true
    property bool barSystem: true
    property bool barNetwork: true
    property bool barTray: true
    property bool barKeyboard: true
    property bool barNotification: true
    property bool barAssistant: true
    property bool barScreenshot: true
    property bool barPower: true
    property bool barWeather: true
    property int trayIconSize: 16

    // ── Launcher ──
    property string launcherMode: "apps"          // apps | wallpapers | web | clipboard | emoji
    property string searchEngine: "google"        // google | ddg | yt | gh | fd | wiki
    property int launcherMaxResults: 8
    property bool appDescriptions: true
    property var emojiRecent: []

    // ── Privacy ──
    property int clipboardLimit: 50

    // ── Music ──
    property bool musicCava: true
    property int cavaBars: 20
    property int cavaSensitivity: 100
    property int marqueeSpeed: 30
    property bool musicArtwork: true

    // ── System ──
    property int monitorInterval: 2               // seconds

    // ── Idle ──
    property int idleLockMin: 8                   // 0 = never
    property int idleSuspendMin: 15               // 0 = never
    property int idleScreenOffMin: 0              // 0 = never
    property bool idleLockOnSuspend: true

    // ── Wallpaper ──
    property int wallpaperRotationMin: 0          // 0 = off
    property string wallpaperFit: "crop"          // crop | fit | stretch | no

    // ── Launcher animation ──
    property string launcherAnimation: "crt"      // crt | fade | none

    readonly property real animationFactor: animationSpeed === "slow" ? 1.6
        : animationSpeed === "fast" ? 0.55 : 1.0

    property bool _loaded: false
    readonly property string storePath: AppPaths.homeDir + "/.config/quickshell/settings.json"

    FileView {
        id: store
        preload: true
        atomicWrites: true
        printErrors: store.loaded
        onLoaded: {
            const txt = store.text().trim()
            if (txt !== "") {
                try {
                    const p = JSON.parse(txt)
                    const b = k => { if (typeof p[k] === "boolean") root[k] = p[k] }
                    const s = k => { if (typeof p[k] === "string" && p[k] !== "") root[k] = p[k] }
                    const n = k => { if (typeof p[k] === "number") root[k] = p[k] }
                    b("animations"); s("animationSpeed")
                    s("terminal"); s("browser"); s("fileManager")
                    b("doNotDisturb"); n("popupDuration"); n("maxPopups")
                    s("weatherCity"); b("weatherFahrenheit")
                    b("clock24h"); b("clockSeconds"); s("dateFormat"); n("firstDayOfWeek")
                    b("barFocusedWindow"); b("barWorkspaces"); b("barMusic"); b("barBattery")
                    b("barSystem"); b("barNetwork"); b("barTray"); b("barKeyboard")
                    b("barNotification"); b("barAssistant"); b("barScreenshot"); b("barPower")
                    b("barWeather"); n("trayIconSize")
                    s("launcherMode"); s("searchEngine"); n("launcherMaxResults"); b("appDescriptions")
                    if (Array.isArray(p.emojiRecent))
                        root.emojiRecent = p.emojiRecent.filter(e => typeof e === "string").slice(0, 32)
                    n("clipboardLimit")
                    b("musicCava"); n("cavaBars"); n("cavaSensitivity"); n("marqueeSpeed"); b("musicArtwork")
                    n("monitorInterval")
                    n("idleLockMin"); n("idleSuspendMin"); n("idleScreenOffMin"); b("idleLockOnSuspend")
                    n("wallpaperRotationMin"); s("wallpaperFit")
                    s("launcherAnimation")
                } catch (e) {
                    console.warn("settings: failed to parse settings.json", e)
                }
            }
            root._loaded = true
            Qt.callLater(root.applyIdle)
        }
        onLoadFailed: if (AppPaths.homeDir !== "") {
            root._loaded = true
            Qt.callLater(root.applyIdle)
        }
    }

    Connections {
        target: AppPaths
        function onHomeDirChanged() { root.load() }
    }

    Timer {
        interval: 450; running: true; repeat: false
        onTriggered: root.load()
    }

    Timer {
        id: saveDebounce
        interval: 250
        onTriggered: root.save()
    }

    function load() {
        if (AppPaths.homeDir === "") return
        store.path = root.storePath
    }

    // ── Idle (swayidle) ──
    readonly property string idleConfText:
        "IDLE_LOCK=" + (root.idleLockMin * 60) + "\n" +
        "IDLE_SUSPEND=" + (root.idleSuspendMin * 60) + "\n" +
        "IDLE_SCREEN_OFF=" + (root.idleScreenOffMin * 60) + "\n" +
        "IDLE_LOCK_ON_SUSPEND=" + (root.idleLockOnSuspend ? 1 : 0) + "\n"

    Process {
        id: idleWriter
        command: ["bash", "-c",
            "mkdir -p \"$1\" && printf '%s' \"$2\" > \"$1/idle.conf\" && " +
            "if [ -x \"$3\" ]; then pkill -x swayidle 2>/dev/null || true; sleep 0.2; setsid -f \"$3\" >/dev/null 2>&1; fi",
            "idle-conf",
            AppPaths.homeDir + "/.config/quickshell",
            root.idleConfText,
            AppPaths.homeDir + "/.config/niri/scripts/idle.sh"]
    }

    function applyIdle() {
        if (!root._loaded || AppPaths.homeDir === "")
            return
        idleWriter.running = false
        idleWriter.running = true
    }

    function scheduleSave() {
        if (root._loaded)
            saveDebounce.restart()
    }

    function useEmoji(emoji) {
        const e = String(emoji ?? "")
        if (e === "")
            return
        const next = root.emojiRecent.filter(x => x !== e)
        next.unshift(e)
        root.emojiRecent = next.slice(0, 32)
        root.scheduleSave()
    }

    function save() {
        if (!root._loaded) return
        store.setText(JSON.stringify({
            animations: root.animations,
            animationSpeed: root.animationSpeed,
            terminal: root.terminal,
            browser: root.browser,
            fileManager: root.fileManager,
            doNotDisturb: root.doNotDisturb,
            popupDuration: root.popupDuration,
            maxPopups: root.maxPopups,
            weatherCity: root.weatherCity,
            weatherFahrenheit: root.weatherFahrenheit,
            clock24h: root.clock24h,
            clockSeconds: root.clockSeconds,
            dateFormat: root.dateFormat,
            firstDayOfWeek: root.firstDayOfWeek,
            barFocusedWindow: root.barFocusedWindow,
            barWorkspaces: root.barWorkspaces,
            barMusic: root.barMusic,
            barBattery: root.barBattery,
            barSystem: root.barSystem,
            barNetwork: root.barNetwork,
            barTray: root.barTray,
            barKeyboard: root.barKeyboard,
            barNotification: root.barNotification,
            barAssistant: root.barAssistant,
            barScreenshot: root.barScreenshot,
            barPower: root.barPower,
            barWeather: root.barWeather,
            trayIconSize: root.trayIconSize,
            launcherMode: root.launcherMode,
            searchEngine: root.searchEngine,
            launcherMaxResults: root.launcherMaxResults,
            appDescriptions: root.appDescriptions,
            emojiRecent: root.emojiRecent,
            clipboardLimit: root.clipboardLimit,
            musicCava: root.musicCava,
            cavaBars: root.cavaBars,
            cavaSensitivity: root.cavaSensitivity,
            marqueeSpeed: root.marqueeSpeed,
            musicArtwork: root.musicArtwork,
            monitorInterval: root.monitorInterval,
            idleLockMin: root.idleLockMin,
            idleSuspendMin: root.idleSuspendMin,
            idleScreenOffMin: root.idleScreenOffMin,
            idleLockOnSuspend: root.idleLockOnSuspend,
            wallpaperRotationMin: root.wallpaperRotationMin,
            wallpaperFit: root.wallpaperFit,
            launcherAnimation: root.launcherAnimation
        }, null, 2))
    }

    function reset() {
        root.animations = true
        root.animationSpeed = "normal"
        root.terminal = "kitty"
        root.browser = "zen"
        root.fileManager = "nautilus"
        root.doNotDisturb = false
        root.popupDuration = 7000
        root.maxPopups = 5
        root.weatherCity = ""
        root.weatherFahrenheit = false
        root.clock24h = true
        root.clockSeconds = false
        root.dateFormat = "ddd, dd/MM"
        root.firstDayOfWeek = 1
        root.barFocusedWindow = true
        root.barWorkspaces = true
        root.barMusic = true
        root.barBattery = true
        root.barSystem = true
        root.barNetwork = true
        root.barTray = true
        root.barKeyboard = true
        root.barNotification = true
        root.barAssistant = true
        root.barScreenshot = true
        root.barPower = true
        root.barWeather = true
        root.trayIconSize = 16
        root.launcherMode = "apps"
        root.searchEngine = "google"
        root.launcherMaxResults = 8
        root.appDescriptions = true
        root.emojiRecent = []
        root.clipboardLimit = 50
        root.musicCava = true
        root.cavaBars = 20
        root.cavaSensitivity = 100
        root.marqueeSpeed = 30
        root.musicArtwork = true
        root.monitorInterval = 2
        root.idleLockMin = 8
        root.idleSuspendMin = 15
        root.idleScreenOffMin = 0
        root.idleLockOnSuspend = true
        root.wallpaperRotationMin = 0
        root.wallpaperFit = "crop"
        root.launcherAnimation = "crt"
        root.save()
    }

    onAnimationsChanged: scheduleSave()
    onAnimationSpeedChanged: scheduleSave()
    onTerminalChanged: scheduleSave()
    onBrowserChanged: scheduleSave()
    onFileManagerChanged: scheduleSave()
    onDoNotDisturbChanged: scheduleSave()
    onPopupDurationChanged: scheduleSave()
    onMaxPopupsChanged: scheduleSave()
    onWeatherCityChanged: scheduleSave()
    onWeatherFahrenheitChanged: scheduleSave()
    onClock24hChanged: scheduleSave()
    onClockSecondsChanged: scheduleSave()
    onDateFormatChanged: scheduleSave()
    onFirstDayOfWeekChanged: scheduleSave()
    onBarFocusedWindowChanged: scheduleSave()
    onBarWorkspacesChanged: scheduleSave()
    onBarMusicChanged: scheduleSave()
    onBarBatteryChanged: scheduleSave()
    onBarSystemChanged: scheduleSave()
    onBarNetworkChanged: scheduleSave()
    onBarTrayChanged: scheduleSave()
    onBarKeyboardChanged: scheduleSave()
    onBarNotificationChanged: scheduleSave()
    onBarAssistantChanged: scheduleSave()
    onBarScreenshotChanged: scheduleSave()
    onBarPowerChanged: scheduleSave()
    onBarWeatherChanged: scheduleSave()
    onTrayIconSizeChanged: scheduleSave()
    onLauncherModeChanged: scheduleSave()
    onSearchEngineChanged: scheduleSave()
    onLauncherMaxResultsChanged: scheduleSave()
    onAppDescriptionsChanged: scheduleSave()
    onClipboardLimitChanged: scheduleSave()
    onMusicCavaChanged: scheduleSave()
    onCavaBarsChanged: scheduleSave()
    onCavaSensitivityChanged: scheduleSave()
    onMarqueeSpeedChanged: scheduleSave()
    onMusicArtworkChanged: scheduleSave()
    onMonitorIntervalChanged: scheduleSave()
    onIdleLockMinChanged: { scheduleSave(); applyIdle() }
    onIdleSuspendMinChanged: { scheduleSave(); applyIdle() }
    onIdleScreenOffMinChanged: { scheduleSave(); applyIdle() }
    onIdleLockOnSuspendChanged: { scheduleSave(); applyIdle() }
    onWallpaperRotationMinChanged: scheduleSave()
    onWallpaperFitChanged: scheduleSave()
    onLauncherAnimationChanged: scheduleSave()
}

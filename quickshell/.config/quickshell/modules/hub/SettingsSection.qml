import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../core"
import "../../services"
import "../../components"
import "."

// Settings hub tab: Material You sidebar (5 areas) + sectioned, scrollable rows.
Item {
    id: root

    property int category: 0
    property int section: -1

    // Slide/fade when changing category or opening a sub-page.
    property real navOffset: 0
    property real navOpacity: 1

    onCategoryChanged: {
        Theme.settingsAccent = root.accent
        root.section = -1
    }

    Component.onCompleted: Theme.settingsAccent = root.accent

    function navigate(n) {
        root.section = n
        root.keybindQuery = ""
        keybindSearchField.text = ""
        flick.contentY = 0
        root.navOffset = 12
        root.navOpacity = 0
        navAnim.restart()
    }

    ParallelAnimation {
        id: navAnim
        NumberAnimation { target: root; property: "navOffset"; to: 0; duration: 160; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "navOpacity"; to: 1; duration: 160; easing.type: Easing.OutCubic }
    }

    // ── Update check (dnf + flatpak) ──
    property int dnfUpdates: 0
    property int flatpakUpdates: 0
    property bool checkingUpdates: false

    function checkUpdates() {
        root.checkingUpdates = true
        dnfCheck.running = false
        dnfCheck.running = true
        flatpakCheck.running = false
        flatpakCheck.running = true
    }

    Process {
        id: dnfCheck
        command: ["bash", "-c", "dnf -q repoquery --upgrades 2>/dev/null | wc -l"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.dnfUpdates = parseInt(this.text.trim()) || 0
                if (!flatpakCheck.running)
                    root.checkingUpdates = false
            }
        }
    }

    Process {
        id: flatpakCheck
        command: ["bash", "-c", "flatpak remote-ls --updates --app 2>/dev/null | wc -l"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.flatpakUpdates = parseInt(this.text.trim()) || 0
                if (!dnfCheck.running)
                    root.checkingUpdates = false
            }
        }
    }

    // ── Keybinds (parsed from the niri config) ──
    property var keybindSections: []
    property string keybindQuery: ""

    readonly property string keybindsPath: AppPaths.homeDir + "/.config/niri/TaianNiriM/keybinds.kdl"

    Process {
        id: bindsReader
        command: ["cat", root.keybindsPath]
        stdout: StdioCollector { onStreamFinished: root.parseBinds(this.text) }
    }

    Timer {
        interval: 600; running: true; repeat: false
        onTriggered: { bindsReader.running = false; bindsReader.running = true }
    }

    Connections {
        target: AppPaths
        function onHomeDirChanged() { bindsReader.running = false; bindsReader.running = true }
    }

    function keyLabel(k) {
        const map = {
            "Shift": "Shift", "Ctrl": "Ctrl", "Alt": "Alt", "Super": "Super",
            "XF86AudioRaiseVolume": "Vol +", "XF86AudioLowerVolume": "Vol \u2212",
            "XF86AudioMute": "Mute", "XF86AudioMicMute": "Mic mute",
            "XF86AudioPlay": "Play", "XF86AudioNext": "Next", "XF86AudioPrev": "Prev",
            "XF86MonBrightnessUp": "Bright +", "XF86MonBrightnessDown": "Bright \u2212",
            "Page_Down": "PgDn", "Page_Up": "PgUp",
            "BracketLeft": "[", "BracketRight": "]",
            "Minus": "\u2212", "Equal": "=", "Comma": ",", "Period": ".",
            "Slash": "/", "BackSpace": "Backspace", "Return": "Enter",
            "Print": "Print", "Tab": "Tab", "Space": "Space",
            "Left": "\u2190", "Right": "\u2192", "Up": "\u2191", "Down": "\u2193",
            "Home": "Home", "End": "End"
        }
        return map[k] !== undefined ? map[k] : k
    }

    function describe(action) {
        const known = {
            'spawn "kitty"': "Open terminal",
            'spawn-sh "env IS_FLOATING=1 kitty --class kitty-floating"': "Open floating terminal",
            'spawn "nemo"': "Open file manager",
            'spawn "flatpak" "run" "app.zen_browser.zen"': "Open Zen Browser",
            'spawn-sh "~/.config/wlogout/launcher.sh"': "Power menu",
            'spawn-sh "qs ipc call power_menu toggle"': "Power menu",
            'spawn-sh "~/.config/quickshell/scripts/session-lock.sh"': "Lock screen",
            'spawn-sh "qs ipc call launcher toggle apps"': "Toggle app launcher",
            'spawn-sh "qs ipc call launcher toggle wallpapers"': "Toggle wallpaper panel",
            'spawn-sh "qs ipc call launcher toggle clipboard"': "Toggle clipboard",
            'spawn-sh "qs ipc call notifications_panel toggle"': "Toggle notifications",
            'spawn-sh "qs ipc call hub toggle home"': "Open hub: Home",
            'spawn-sh "qs ipc call hub toggle date"': "Open hub: Date",
            'spawn-sh "qs ipc call hub toggle tasks"': "Open hub: Tasks",
            'spawn-sh "qs ipc call assistant_panel toggle"': "Toggle assistant",
            'spawn-sh "qs ipc call music_menu toggle"': "Music menu",
            'spawn-sh "qs ipc call network_menu toggle"': "Network menu",
            'spawn-sh "qs ipc call bar_popup close"': "Close popups",
            'spawn "quickshell" "ipc" "call" "osd" "volumeUp"': "Volume up",
            'spawn "quickshell" "ipc" "call" "osd" "volumeDown"': "Volume down",
            'spawn "quickshell" "ipc" "call" "osd" "volumeMute"': "Mute volume",
            'spawn "quickshell" "ipc" "call" "osd" "brightnessUp"': "Brightness up",
            'spawn "quickshell" "ipc" "call" "osd" "brightnessDown"': "Brightness down",
            'spawn "quickshell" "ipc" "call" "osd" "micMute"': "Mute microphone",
            'spawn "quickshell" "ipc" "call" "osd" "mediaPlayPause"': "Play / pause",
            'spawn "quickshell" "ipc" "call" "osd" "mediaNext"': "Next track",
            'spawn "quickshell" "ipc" "call" "osd" "mediaPrevious"': "Previous track",
            'switch-layout "next"': "Next keyboard layout",
            'switch-layout "prev"': "Previous keyboard layout"
        }
        if (known[action] !== undefined)
            return known[action]

        let m = action.match(/^focus-workspace\s+"?(\w+)"?$/)
        if (m) return "Go to workspace " + m[1]
        m = action.match(/^move-column-to-workspace\s+"?(\w+)"?$/)
        if (m) return "Move column to workspace " + m[1]

        const text = action.replace(/-/g, " ").replace(/\s+/g, " ").trim()
        return text.charAt(0).toUpperCase() + text.slice(1)
    }

    function parseBinds(text) {
        const lines = String(text ?? "").split("\n")
        const sections = []
        let current = null
        let inBinds = false
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim()
            if (!inBinds) {
                if (line.startsWith("binds"))
                    inBinds = true
                continue
            }
            if (line === "}")
                break
            if (line.startsWith("// ====")) {
                const nx = (lines[i + 1] ?? "").trim()
                if (nx.startsWith("//")) {
                    const title = nx.replace(/^\/\/\s*/, "").trim()
                    if (title !== "" && title.indexOf("====") < 0) {
                        const clean = title.replace(/\s*\([^)]*\)\s*$/, "").trim()
                        current = { title: clean, binds: [] }
                        sections.push(current)
                    }
                    i++
                    // Skip the closing "// ====" line of the header block.
                    if (((lines[i + 1] ?? "").trim()).startsWith("// ===="))
                        i++
                }
                continue
            }
            if (line.startsWith("//"))
                continue
            const m = line.match(/^([A-Za-z0-9+_\-]+)(?:\s+[^{]+)?\s*\{\s*(.*?)\s*;?\s*\}\s*$/)
            if (m && current) {
                const action = m[2].replace(/;\s*$/, "")
                current.binds.push({
                    keys: m[1],
                    keyLabels: m[1].split("+").map(root.keyLabel),
                    action: action,
                    label: root.describe(action)
                })
            }
        }
        root.keybindSections = sections
    }

    function filteredBinds(section) {
        const q = root.keybindQuery.trim().toLowerCase()
        if (q === "")
            return section.binds
        return section.binds.filter(b =>
            b.keys.toLowerCase().indexOf(q) >= 0
            || b.label.toLowerCase().indexOf(q) >= 0)
    }

    // Total matches across every section (for the "No matches" state).
    function matchCount() {
        let total = 0
        for (const section of root.keybindSections)
            total += root.filteredBinds(section).length
        return total
    }

    readonly property var categories: [
        { label: "General", icon: "settings.svg", accent: Theme.primary },
        { label: "Interface", icon: "widgets.svg", accent: Theme.secondary },
        { label: "Applications", icon: "apps.svg", accent: Theme.tertiary },
        { label: "Alerts & power", icon: "notifications.svg", accent: Theme.err },
        { label: "Keybinds", icon: "keyboard.svg", accent: Theme.primary },
        { label: "About", icon: "fedora_2.svg", accent: Theme.secondary }
    ]

    readonly property color accent: categories[Math.max(0,
        Math.min(categories.length - 1, root.category))].accent

    // Interface sub-pages (order must match root.navigate(n) calls).
    readonly property var subsections: [
        { title: "Bar", icon: "widgets.svg" },
        { title: "Clock & date", icon: "calendar.svg" },
        { title: "Weather", icon: "thunder.svg" },
        { title: "Playback", icon: "note-music.svg" },
        { title: "Wallpaper", icon: "image.svg" }
    ]

    RowLayout {
        anchors.fill: parent
        spacing: 14

        // ── Sidebar ──
        Column {
            Layout.preferredWidth: 176
            Layout.fillHeight: true
            spacing: 4

            Repeater {
                model: root.categories

                Rectangle {
                    id: catItem
                    required property var modelData
                    required property int index

                    width: parent.width
                    height: 38
                    radius: 12
                    color: index === root.category
                        ? Theme.surfaceActiveFill(catItem.modelData.accent)
                        : (catMa.containsMouse
                            ? Theme.surfaceHoverFor(catItem.modelData.accent)
                            : Theme.surfaceControlFillFor(catItem.modelData.accent))
                    border.width: Theme.surfaceBorderWidth
                    border.color: index === root.category
                        ? Theme.surfaceActiveBorder(catItem.modelData.accent)
                        : Theme.surfaceControlBorderFor(catItem.modelData.accent)
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10

                        SvgIcon {
                            source: AppPaths.iconsDir + catItem.modelData.icon
                            size: 15
                            tint: catItem.modelData.accent
                            opacity: catItem.index === root.category ? 1 : 0.7
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        AppText {
                            text: catItem.modelData.label
                            color: catItem.index === root.category ? Theme.inkSurf : Theme.inkSurfVar
                            font.pixelSize: 12
                            font.bold: catItem.index === root.category
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: catMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { root.category = catItem.index; root.navigate(-1) }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillHeight: true
            width: 1
            color: Theme.glassMode ? Theme.surfaceOverlay(root.accent, 0.25) : Theme.outlineVariant
        }

        // ── Content ──
        Flickable {
            id: flick
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: contentCol
                width: flick.width
                spacing: 16
                opacity: root.navOpacity
                transform: Translate { x: root.navOffset }

                // ═══════════════════ GENERAL ═══════════════════
                SettingGroup {
                    visible: root.category === 0
                    Layout.fillWidth: true
                    icon: "widgets.svg"
                    label: "Appearance"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "widgets.svg"
                        title: "Animations"
                        description: "Shell transitions (menus, launcher, panels)."
                        SettingToggle {
                            checked: SettingsService.animations
                            onToggled: SettingsService.animations = !SettingsService.animations
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "refresh.svg"
                        title: "Animation speed"
                        description: "Speed multiplier for shell transitions."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 132
                            implicitHeight: 34
                            model: ["Slow", "Normal", "Fast"]
                            currentIndex: ["slow", "normal", "fast"].indexOf(SettingsService.animationSpeed)
                            onActivated: index => SettingsService.animationSpeed = ["slow", "normal", "fast"][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "widgets.svg"
                        title: "Launcher animation"
                        description: "Enter animation style for the launcher."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 120
                            implicitHeight: 34
                            model: ["CRT", "Fade", "None"]
                            currentIndex: ["crt", "fade", "none"].indexOf(SettingsService.launcherAnimation)
                            onActivated: index => SettingsService.launcherAnimation = ["crt", "fade", "none"][index]
                        }
                    }
                }

                SettingGroup {
                    visible: root.category === 0
                    Layout.fillWidth: true
                    icon: "settings.svg"
                    label: "System"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "cpu.svg"
                        title: "Monitor refresh"
                        description: "Update interval for the CPU/RAM/temp meters."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 100
                            implicitHeight: 34
                            model: [1, 2, 3, 5]
                            currentIndex: [1, 2, 3, 5].indexOf(SettingsService.monitorInterval)
                            onActivated: index => SettingsService.monitorInterval = [1, 2, 3, 5][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "trash.svg"
                        title: "Reset settings"
                        description: "Restore every option to its default value."
                        SettingButton {
                            text: "Reset"
                            onClicked: SettingsService.reset()
                        }
                    }
                }

                // Global keybind search: always visible in the Keybinds area and
                // searching across every section.
                SettingGroup {
                    visible: root.category === 4
                    Layout.fillWidth: true
                    icon: "keyboard.svg"
                    label: "Keybinds"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "magnifying.svg"
                        title: "Search"
                        description: "Search all sections."
                        SettingText {
                            id: keybindSearchField
                            implicitWidth: 190
                            placeholder: "Filter\u2026"
                            onTextEdited: root.keybindQuery = text
                        }
                    }
                }

                // Sub-page header (Interface + Keybinds): "‹ Back" + section pill.
                RowLayout {
                    visible: (root.category === 1 || root.category === 4) && root.section >= 0
                    Layout.fillWidth: true
                    spacing: 8

                    SettingLink {
                        Layout.preferredWidth: 110
                        back: true
                        onClicked: root.navigate(-1)
                    }

                    Item { Layout.fillWidth: true }

                    SectionTitle {
                        Layout.alignment: Qt.AlignVCenter
                        tinted: true
                        accent: Theme.settingsAccent
                        icon: root.category === 1
                            ? (root.subsections[root.section]?.icon ?? "")
                            : "keyboard.svg"
                        label: root.category === 1
                            ? (root.subsections[root.section]?.title ?? "")
                            : (root.keybindSections[root.section]?.title ?? "")
                    }
                }

                SettingGroup {
                    visible: root.category === 1 && root.section < 0
                    Layout.fillWidth: true
                    icon: "widgets.svg"
                    label: "Interface"

                    SettingLink {
                        Layout.fillWidth: true
                        icon: "widgets.svg"
                        title: "Bar"
                        description: "Show or hide bar modules, tray size."
                        onClicked: root.navigate(0)
                    }
                    SettingLink {
                        Layout.fillWidth: true
                        icon: "calendar.svg"
                        title: "Clock & date"
                        description: "Format, seconds and week start."
                        onClicked: root.navigate(1)
                    }
                    SettingLink {
                        Layout.fillWidth: true
                        icon: "thunder.svg"
                        title: "Weather"
                        description: "City and temperature units."
                        onClicked: root.navigate(2)
                    }
                    SettingLink {
                        Layout.fillWidth: true
                        icon: "note-music.svg"
                        title: "Playback"
                        description: "Cava visualizer and marquee."
                        onClicked: root.navigate(3)
                    }
                    SettingLink {
                        Layout.fillWidth: true
                        icon: "image.svg"
                        title: "Wallpaper"
                        description: "Rotation and fit mode."
                        onClicked: root.navigate(4)
                    }
                }

                SettingGroup {
                    visible: root.category === 1 && root.section === 0
                    Layout.fillWidth: true
                    icon: "widgets.svg"
                    label: "Bar"
                    showTitle: false

                    SettingRow { Layout.fillWidth: true; icon: "fedora_2.svg"; title: "Focused window"; description: "App icon and window title on the left."
                        SettingToggle { checked: SettingsService.barFocusedWindow; onToggled: SettingsService.barFocusedWindow = !SettingsService.barFocusedWindow } }

                    SettingRow { Layout.fillWidth: true; icon: "apps.svg"; title: "Workspaces"; description: "Workspace pills with app icons."
                        SettingToggle { checked: SettingsService.barWorkspaces; onToggled: SettingsService.barWorkspaces = !SettingsService.barWorkspaces } }

                    SettingRow { Layout.fillWidth: true; icon: "note-music.svg"; title: "Music pill"; description: "Now playing title next to the workspaces."
                        SettingToggle { checked: SettingsService.barMusic; onToggled: SettingsService.barMusic = !SettingsService.barMusic } }

                    SettingRow { Layout.fillWidth: true; icon: "battery-4.svg"; title: "Battery"; description: "Battery percentage pill."
                        SettingToggle { checked: SettingsService.barBattery; onToggled: SettingsService.barBattery = !SettingsService.barBattery } }

                    SettingRow { Layout.fillWidth: true; icon: "cpu.svg"; title: "System meters"; description: "CPU, RAM and temperature rings."
                        SettingToggle { checked: SettingsService.barSystem; onToggled: SettingsService.barSystem = !SettingsService.barSystem } }

                    SettingRow { Layout.fillWidth: true; icon: "wifi-full1.svg"; title: "Network"; description: "Wi-Fi and Bluetooth status pill."
                        SettingToggle { checked: SettingsService.barNetwork; onToggled: SettingsService.barNetwork = !SettingsService.barNetwork } }

                    SettingRow { Layout.fillWidth: true; icon: "packages.svg"; title: "Tray"; description: "System tray chevron."
                        SettingToggle { checked: SettingsService.barTray; onToggled: SettingsService.barTray = !SettingsService.barTray } }

                    SettingRow { Layout.fillWidth: true; icon: "keyboard.svg"; title: "Keyboard layout"; description: "Current layout indicator."
                        SettingToggle { checked: SettingsService.barKeyboard; onToggled: SettingsService.barKeyboard = !SettingsService.barKeyboard } }

                    SettingRow { Layout.fillWidth: true; icon: "notifications.svg"; title: "Notifications"; description: "Bell with unread count."
                        SettingToggle { checked: SettingsService.barNotification; onToggled: SettingsService.barNotification = !SettingsService.barNotification } }

                    SettingRow { Layout.fillWidth: true; icon: "ai1.svg"; title: "Assistant"; description: "AI / translator shortcut."
                        SettingToggle { checked: SettingsService.barAssistant; onToggled: SettingsService.barAssistant = !SettingsService.barAssistant } }

                    SettingRow { Layout.fillWidth: true; icon: "screenshot.svg"; title: "Screenshot"; description: "Screenshot shortcut."
                        SettingToggle { checked: SettingsService.barScreenshot; onToggled: SettingsService.barScreenshot = !SettingsService.barScreenshot } }

                    SettingRow { Layout.fillWidth: true; icon: "power.svg"; title: "Power"; description: "Power menu shortcut."
                        SettingToggle { checked: SettingsService.barPower; onToggled: SettingsService.barPower = !SettingsService.barPower } }

                    SettingRow { Layout.fillWidth: true; icon: "thunder.svg"; title: "Weather in the bar"; description: "Show the temperature next to the date."
                        SettingToggle { checked: SettingsService.barWeather; onToggled: SettingsService.barWeather = !SettingsService.barWeather } }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "apps.svg"
                        title: "Tray icon size"
                        description: "Size of the tray chevron icon."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 100
                            implicitHeight: 34
                            model: [14, 16, 18, 20]
                            currentIndex: [14, 16, 18, 20].indexOf(SettingsService.trayIconSize)
                            onActivated: index => SettingsService.trayIconSize = [14, 16, 18, 20][index]
                        }
                    }
                }

                SettingGroup {
                    visible: root.category === 1 && root.section === 1
                    Layout.fillWidth: true
                    icon: "calendar.svg"
                    label: "Clock & date"
                    showTitle: false

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "simple-clock.svg"
                        title: "24-hour clock"
                        description: "Use 24h format in the bar."
                        SettingToggle {
                            checked: SettingsService.clock24h
                            onToggled: SettingsService.clock24h = !SettingsService.clock24h
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "simple-clock.svg"
                        title: "Show seconds"
                        description: "Include seconds in the bar clock."
                        SettingToggle {
                            checked: SettingsService.clockSeconds
                            onToggled: SettingsService.clockSeconds = !SettingsService.clockSeconds
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "calendar.svg"
                        title: "Date format"
                        description: "How the date is shown in the bar."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 140
                            implicitHeight: 34
                            model: ["ddd, dd/MM", "dd/MM", "MM/dd", "ddd, dd MMM"]
                            currentIndex: ["ddd, dd/MM", "dd/MM", "MM/dd", "ddd, dd MMM"].indexOf(SettingsService.dateFormat)
                            onActivated: index => SettingsService.dateFormat = ["ddd, dd/MM", "dd/MM", "MM/dd", "ddd, dd MMM"][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "calendar.svg"
                        title: "First day of week"
                        description: "Calendar week starts on this day."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 120
                            implicitHeight: 34
                            model: ["Monday", "Sunday"]
                            currentIndex: SettingsService.firstDayOfWeek === 7 ? 1 : 0
                            onActivated: index => SettingsService.firstDayOfWeek = index === 1 ? 7 : 1
                        }
                    }
                }

                SettingGroup {
                    visible: root.category === 1 && root.section === 2
                    Layout.fillWidth: true
                    icon: "thunder.svg"
                    label: "Weather"
                    showTitle: false

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "globe.svg"
                        title: "City"
                        description: "Leave empty to detect automatically."
                        SettingText {
                            placeholder: "Automatic"
                            text: SettingsService.weatherCity
                            onAccepted: SettingsService.weatherCity = text.trim()
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "temperature.svg"
                        title: "Units"
                        description: "Temperature unit in the bar and the weather card."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 100
                            implicitHeight: 34
                            model: ["°C", "°F"]
                            currentIndex: SettingsService.weatherFahrenheit ? 1 : 0
                            onActivated: index => SettingsService.weatherFahrenheit = (index === 1)
                        }
                    }
                }

                SettingGroup {
                    visible: root.category === 1 && root.section === 3
                    Layout.fillWidth: true
                    icon: "note-music.svg"
                    label: "Playback"
                    showTitle: false

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "volume.svg"
                        title: "Cava visualizer"
                        description: "Equalizer bars behind the music pill."
                        SettingToggle {
                            checked: SettingsService.musicCava
                            onToggled: SettingsService.musicCava = !SettingsService.musicCava
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "widgets.svg"
                        title: "Cava bars"
                        description: "Number of equalizer bars."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 100
                            implicitHeight: 34
                            model: [12, 20, 32]
                            currentIndex: [12, 20, 32].indexOf(SettingsService.cavaBars)
                            onActivated: index => SettingsService.cavaBars = [12, 20, 32][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "volume.svg"
                        title: "Cava sensitivity"
                        description: "How strongly the bars react."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 100
                            implicitHeight: 34
                            model: [50, 100, 150, 200]
                            currentIndex: [50, 100, 150, 200].indexOf(SettingsService.cavaSensitivity)
                            onActivated: index => SettingsService.cavaSensitivity = [50, 100, 150, 200][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "repeat-all.svg"
                        title: "Marquee speed"
                        description: "Scroll speed of long titles (px/s)."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 100
                            implicitHeight: 34
                            model: [20, 30, 45, 60]
                            currentIndex: [20, 30, 45, 60].indexOf(SettingsService.marqueeSpeed)
                            onActivated: index => SettingsService.marqueeSpeed = [20, 30, 45, 60][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "image.svg"
                        title: "Album art"
                        description: "Show the cover next to the title."
                        SettingToggle {
                            checked: SettingsService.musicArtwork
                            onToggled: SettingsService.musicArtwork = !SettingsService.musicArtwork
                        }
                    }
                }

                SettingGroup {
                    visible: root.category === 1 && root.section === 4
                    Layout.fillWidth: true
                    icon: "image.svg"
                    label: "Wallpaper"
                    showTitle: false

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "refresh.svg"
                        title: "Rotation"
                        description: "Change the wallpaper automatically."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 120
                            implicitHeight: 34
                            model: ["Off", "15 min", "1 h", "6 h", "1 day"]
                            currentIndex: [0, 15, 60, 360, 1440].indexOf(SettingsService.wallpaperRotationMin)
                            onActivated: index => SettingsService.wallpaperRotationMin = [0, 15, 60, 360, 1440][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "image.svg"
                        title: "Fit mode"
                        description: "How the image is scaled to the screen."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 120
                            implicitHeight: 34
                            model: ["Crop", "Fit", "Stretch", "None"]
                            currentIndex: ["crop", "fit", "stretch", "no"].indexOf(SettingsService.wallpaperFit)
                            onActivated: index => SettingsService.wallpaperFit = ["crop", "fit", "stretch", "no"][index]
                        }
                    }
                }

                // ═══════════════════ APPLICATIONS ═══════════════════
                SettingGroup {
                    visible: root.category === 2
                    Layout.fillWidth: true
                    icon: "apps.svg"
                    label: "Default apps"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "apps.svg"
                        title: "Terminal"
                        description: "Used by the launcher and btop."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 132
                            implicitHeight: 34
                            model: ["Kitty", "Alacritty", "Foot", "WezTerm"]
                            currentIndex: ["kitty", "alacritty", "foot", "wezterm"].indexOf(SettingsService.terminal)
                            onActivated: index => SettingsService.terminal = ["kitty", "alacritty", "foot", "wezterm"][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "globe.svg"
                        title: "Browser"
                        description: "Used by the launcher's Web mode."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 132
                            implicitHeight: 34
                            model: ["Zen", "Firefox", "Chromium", "Brave"]
                            currentIndex: ["zen", "firefox", "chromium", "brave"].indexOf(SettingsService.browser)
                            onActivated: index => SettingsService.browser = ["zen", "firefox", "chromium", "brave"][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "files.svg"
                        title: "File manager"
                        description: "Preferred file manager."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 132
                            implicitHeight: 34
                            model: ["Nautilus", "Dolphin", "Thunar"]
                            currentIndex: ["nautilus", "dolphin", "thunar"].indexOf(SettingsService.fileManager)
                            onActivated: index => SettingsService.fileManager = ["nautilus", "dolphin", "thunar"][index]
                        }
                    }
                }

                SettingGroup {
                    visible: root.category === 2
                    Layout.fillWidth: true
                    icon: "magnifying.svg"
                    label: "Launcher"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "apps.svg"
                        title: "Default mode"
                        description: "Mode opened by the app launcher shortcut."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 132
                            implicitHeight: 34
                            model: ["Apps", "Wallpapers", "Web", "Clipboard", "Emoji"]
                            currentIndex: ["apps", "wallpapers", "web", "clipboard", "emoji"].indexOf(SettingsService.launcherMode)
                            onActivated: index => SettingsService.launcherMode = ["apps", "wallpapers", "web", "clipboard", "emoji"][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "globe.svg"
                        title: "Search engine"
                        description: "Default engine in the Web mode."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 150
                            implicitHeight: 34
                            model: ["Google", "DuckDuckGo", "YouTube", "GitHub", "Fedora Docs", "Wikipedia"]
                            currentIndex: ["google", "ddg", "yt", "gh", "fd", "wiki"].indexOf(SettingsService.searchEngine)
                            onActivated: index => SettingsService.searchEngine = ["google", "ddg", "yt", "gh", "fd", "wiki"][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "magnifying.svg"
                        title: "Max results"
                        description: "Maximum items listed while searching."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 100
                            implicitHeight: 34
                            model: [5, 8, 12, 16]
                            currentIndex: [5, 8, 12, 16].indexOf(SettingsService.launcherMaxResults)
                            onActivated: index => SettingsService.launcherMaxResults = [5, 8, 12, 16][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "pencil.svg"
                        title: "App descriptions"
                        description: "Show the subtitle under each app name."
                        SettingToggle {
                            checked: SettingsService.appDescriptions
                            onToggled: SettingsService.appDescriptions = !SettingsService.appDescriptions
                        }
                    }
                }

                SettingGroup {
                    visible: root.category === 2
                    Layout.fillWidth: true
                    icon: "lock.svg"
                    label: "Data & privacy"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "clipboard-attachment.svg"
                        title: "Clipboard history limit"
                        description: "Number of clipboard entries kept."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 100
                            implicitHeight: 34
                            model: [10, 50, 100]
                            currentIndex: [10, 50, 100].indexOf(SettingsService.clipboardLimit)
                            onActivated: index => SettingsService.clipboardLimit = [10, 50, 100][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "trash.svg"
                        title: "Clear clipboard history"
                        description: "Delete every stored clipboard entry."
                        SettingButton {
                            text: "Clear"
                            onClicked: ClipboardService.clear()
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "trash.svg"
                        title: "Clear launcher usage"
                        description: "Reset the app ranking learned by the launcher."
                        SettingButton {
                            text: "Clear"
                            onClicked: LauncherUsage.clear()
                        }
                    }
                }

                // ═══════════════════ ALERTS & POWER ═══════════════════
                SettingGroup {
                    visible: root.category === 3
                    Layout.fillWidth: true
                    icon: "notifications.svg"
                    label: "Notifications"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "no-notification.svg"
                        title: "Do not disturb"
                        description: "Keep notifications in the panel but suppress popups."
                        SettingToggle {
                            checked: SettingsService.doNotDisturb
                            onToggled: SettingsService.doNotDisturb = !SettingsService.doNotDisturb
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "notifications.svg"
                        title: "Popup duration"
                        description: "How long a notification toast stays on screen."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 120
                            implicitHeight: 34
                            model: ["3 s", "5 s", "7 s", "10 s", "Never"]
                            currentIndex: [3000, 5000, 7000, 10000, 0].indexOf(SettingsService.popupDuration)
                            onActivated: index => SettingsService.popupDuration = [3000, 5000, 7000, 10000, 0][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "notes.svg"
                        title: "Popup stack"
                        description: "Maximum notification toasts stacked on screen."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 120
                            implicitHeight: 34
                            model: [3, 5, 8]
                            currentIndex: [3, 5, 8].indexOf(SettingsService.maxPopups)
                            onActivated: index => SettingsService.maxPopups = [3, 5, 8][index]
                        }
                    }
                }

                SettingGroup {
                    visible: root.category === 3
                    Layout.fillWidth: true
                    icon: "sleep.svg"
                    label: "Idle & power"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "lock.svg"
                        title: "Lock after"
                        description: "Inactivity before locking the screen."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 120
                            implicitHeight: 34
                            model: ["Never", "5 min", "8 min", "10 min", "15 min", "30 min", "1 h"]
                            currentIndex: [0, 5, 8, 10, 15, 30, 60].indexOf(SettingsService.idleLockMin)
                            onActivated: index => SettingsService.idleLockMin = [0, 5, 8, 10, 15, 30, 60][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "sleep.svg"
                        title: "Suspend after"
                        description: "Inactivity before suspending."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 120
                            implicitHeight: 34
                            model: ["Never", "15 min", "30 min", "1 h", "2 h"]
                            currentIndex: [0, 15, 30, 60, 120].indexOf(SettingsService.idleSuspendMin)
                            onActivated: index => SettingsService.idleSuspendMin = [0, 15, 30, 60, 120][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "brightness.svg"
                        title: "Screen off after"
                        description: "Turn monitors off (DPMS) after inactivity."
                        MiniComboBox {
                            accent: Theme.settingsAccent
                            displayWidth: 120
                            implicitHeight: 34
                            model: ["Never", "5 min", "10 min", "15 min", "30 min"]
                            currentIndex: [0, 5, 10, 15, 30].indexOf(SettingsService.idleScreenOffMin)
                            onActivated: index => SettingsService.idleScreenOffMin = [0, 5, 10, 15, 30][index]
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "lock.svg"
                        title: "Lock before suspend"
                        description: "Lock the session when going to sleep."
                        SettingToggle {
                            checked: SettingsService.idleLockOnSuspend
                            onToggled: SettingsService.idleLockOnSuspend = !SettingsService.idleLockOnSuspend
                        }
                    }
                }

                // ═══════════════════ KEYBINDS ═══════════════════
                SettingGroup {
                    visible: root.category === 4 && root.section < 0 && root.keybindQuery === ""
                    Layout.fillWidth: true
                    icon: "keyboard.svg"
                    label: "Keybinds"
                    showTitle: false

                    Repeater {
                        model: root.keybindSections

                        delegate: SettingLink {
                            id: kbLink
                            required property var modelData
                            required property int index

                            Layout.fillWidth: true
                            icon: "keyboard.svg"
                            title: modelData.title
                            description: modelData.binds.length + " shortcuts"
                            onClicked: root.navigate(kbLink.index)
                        }
                    }
                }

                // Cross-section results (shown while a query is active).
                ColumnLayout {
                    visible: root.category === 4 && root.keybindQuery !== ""
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: root.keybindSections

                        delegate: ColumnLayout {
                            id: kbResultGroup
                            required property var modelData

                            Layout.fillWidth: true
                            visible: root.filteredBinds(kbResultGroup.modelData).length > 0
                            spacing: 6

                            SectionTitle {
                                tinted: true
                                accent: Theme.settingsAccent
                                icon: "keyboard.svg"
                                label: kbResultGroup.modelData.title
                            }

                            Repeater {
                                model: root.filteredBinds(kbResultGroup.modelData)

                                KeybindRow {
                                    Layout.fillWidth: true
                                    keys: modelData.keyLabels
                                    action: modelData.label
                                }
                            }
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        visible: root.matchCount() === 0
                        icon: "magnifying.svg"
                        title: "No matches"
                        description: "Try another key or action."
                    }
                }

                // Binds of the section currently open.
                ColumnLayout {
                    visible: root.category === 4 && root.section >= 0 && root.keybindQuery === ""
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: (root.section >= 0 && root.keybindSections[root.section])
                            ? root.keybindSections[root.section].binds
                            : []

                        KeybindRow {
                            Layout.fillWidth: true
                            keys: modelData.keyLabels
                            action: modelData.label
                        }
                    }
                }

                // ═══════════════════ ABOUT ═══════════════════
                SettingGroup {
                    visible: root.category === 5
                    Layout.fillWidth: true
                    icon: "fedora_2.svg"
                    label: "System"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "fedora_2.svg"
                        title: "Distribution"
                        description: SystemInfoService.distro !== "" ? SystemInfoService.distro : "—"
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "cpu.svg"
                        title: "Kernel"
                        description: SystemInfoService.kernel !== "" ? SystemInfoService.kernel : "—"
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "simple-clock.svg"
                        title: "Uptime"
                        description: SystemInfoService.uptime !== "" ? SystemInfoService.uptime : "—"
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "apps.svg"
                        title: "Compositor"
                        description: SystemInfoService.niriVersion !== "" ? SystemInfoService.niriVersion : "—"
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "settings.svg"
                        title: "Shell"
                        description: SystemInfoService.quickshellVersion !== "" ? SystemInfoService.quickshellVersion : "—"
                    }
                }

                SettingGroup {
                    visible: root.category === 5
                    Layout.fillWidth: true
                    icon: "cpu.svg"
                    label: "Hardware"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "cpu.svg"
                        title: "CPU"
                        description: (SystemInfoService.cpu !== "" ? SystemInfoService.cpu : "—")
                            + (SystemInfoService.cpuThreads !== "" ? "  ·  " + SystemInfoService.cpuThreads + " threads" : "")
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "image.svg"
                        title: "GPU"
                        description: SystemInfoService.gpu !== "" ? SystemInfoService.gpu : "—"
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "ram.svg"
                        title: "Memory"
                        description: (SystemInfoService.ramTotal !== "" ? SystemInfoService.ramTotal : "—")
                            + "  ·  " + SystemMonitorService.ramUsage + "% used"
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "files.svg"
                        title: "Disk free (/)"
                        description: SystemInfoService.diskFree !== "" ? SystemInfoService.diskFree : "—"
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "widgets.svg"
                        title: "Displays"
                        description: SystemInfoService.displays !== "" ? SystemInfoService.displays : "—"
                    }
                }

                SettingGroup {
                    visible: root.category === 5
                    Layout.fillWidth: true
                    icon: "refresh.svg"
                    label: "Updates"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "refresh.svg"
                        title: "Check for updates"
                        description: root.checkingUpdates ? "Checking…" : "Scan dnf and Flatpak for upgrades."
                        SettingButton {
                            text: root.checkingUpdates ? "Checking…" : "Check"
                            onClicked: root.checkUpdates()
                        }
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "ghost.svg"
                        title: "DNF packages"
                        description: root.checkingUpdates ? "…" : root.dnfUpdates + " upgrade(s) available"
                    }

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "packages.svg"
                        title: "Flatpak apps"
                        description: root.checkingUpdates ? "…" : root.flatpakUpdates + " update(s) available"
                    }
                }

                SettingGroup {
                    visible: root.category === 5
                    Layout.fillWidth: true
                    icon: "image.svg"
                    label: "Theme"

                    SettingRow {
                        Layout.fillWidth: true
                        icon: "image.svg"
                        title: "Theme file"
                        description: AppPaths.themeFilePath
                    }
                }

                SettingGroup {
                    visible: root.category === 5
                    Layout.fillWidth: true
                    icon: "settings.svg"
                    label: "Actions"

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Item { Layout.fillWidth: true }
                        SettingButton {
                            text: "Reload shell"
                            primary: true
                            onClicked: Quickshell.reload(false)
                        }
                        SettingButton {
                            text: "Open config"
                            onClicked: Quickshell.execDetached(["xdg-open", Quickshell.shellDir])
                        }
                    }
                }
            }
        }
    }
}

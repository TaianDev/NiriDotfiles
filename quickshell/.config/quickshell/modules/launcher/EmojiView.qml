import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../core"
import "../../services"
import "../../components"

// Emoji picker: categories, search, recents, grid and clipboard copy.
Item {
    id: root

    property string query: ""
    property int currentIndex: -1
    property var allEmojis: []
    property var filtered: []
    property int category: 0

    signal copied()

    readonly property var categories: [
        { key: "recent", label: "Recent" },
        { key: "Smileys & Emotion", label: "Smileys" },
        { key: "People & Body", label: "People" },
        { key: "Animals & Nature", label: "Nature" },
        { key: "Food & Drink", label: "Food" },
        { key: "Travel & Places", label: "Travel" },
        { key: "Activities", label: "Activities" },
        { key: "Objects", label: "Objects" },
        { key: "Symbols", label: "Symbols" },
        { key: "Flags", label: "Flags" }
    ]

    readonly property int columns: Math.max(1, Math.floor(grid.width / grid.cellWidth))
    property string hoverName: ""
    property real hoverX: 0
    property real hoverY: 0

    function showTip(name, item) {
        if (!name || !item)
            return
        const p = item.mapToItem(root, item.width / 2, 0)
        root.hoverName = name
        root.hoverX = p.x
        root.hoverY = p.y
    }

    function hideTip(name) {
        if (root.hoverName === name)
            root.hoverName = ""
    }

    function refresh() {
        const q = root.query.trim().toLowerCase()
        const src = root.allEmojis
        const out = []

        if (q !== "") {
            for (let i = 0; i < src.length; i++) {
                const item = src[i]
                const haystack = (item.n + " " + item.g + " " + item.s).toLowerCase()
                if (haystack.indexOf(q) >= 0)
                    out.push(item)
            }
        } else if (root.category === 0) {
            const byEmoji = ({})
            for (let i = 0; i < src.length; i++)
                byEmoji[src[i].e] = src[i]
            const recent = SettingsService.emojiRecent || []
            for (let i = 0; i < recent.length; i++) {
                const item = byEmoji[recent[i]]
                if (item)
                    out.push(item)
            }
        } else {
            const key = root.categories[root.category].key
            for (let i = 0; i < src.length; i++) {
                if (src[i].g === key)
                    out.push(src[i])
            }
        }

        root.filtered = out
        root.hoverName = ""
        root.currentIndex = out.length > 0 ? 0 : -1
        Qt.callLater(() => {
            grid.positionViewAtBeginning()
            if (out.length > 0)
                grid.positionViewAtIndex(0, GridView.Contain)
        })
    }

    function clampIndex(value) {
        if (root.filtered.length === 0)
            return -1
        return Math.max(0, Math.min(root.filtered.length - 1, value))
    }

    function moveHorizontal(delta) {
        const next = root.clampIndex(root.currentIndex + delta)
        if (next === root.currentIndex)
            return
        root.currentIndex = next
        grid.positionViewAtIndex(next, GridView.Contain)
    }

    function moveVertical(delta) {
        const next = root.clampIndex(root.currentIndex + delta * root.columns)
        if (next === root.currentIndex)
            return
        root.currentIndex = next
        grid.positionViewAtIndex(next, GridView.Contain)
    }

    function activateCurrent() {
        if (root.currentIndex >= 0 && root.currentIndex < root.filtered.length)
            root.pick(root.filtered[root.currentIndex])
    }

    function pick(item) {
        if (!item || !item.e)
            return
        SettingsService.useEmoji(item.e)
        Quickshell.execDetached(["bash", "-c", "printf '%s' \"$1\" | wl-copy", "_", item.e])
        root.copied()
    }

    onQueryChanged: refresh()
    onCategoryChanged: refresh()
    Component.onCompleted: {
        // Show the first real section on a fresh profile; Recent remains first
        // once the user has copied at least one emoji.
        root.category = (SettingsService.emojiRecent && SettingsService.emojiRecent.length > 0) ? 0 : 1
        root.refresh()
    }

    Connections {
        target: SettingsService
        function onEmojiRecentChanged() {
            if (root.query.trim() === "" && root.category === 0)
                root.refresh()
        }
    }

    FileView {
        id: dataFile
        path: Qt.resolvedUrl("../../assets/emoji.json")
        preload: true
        onLoaded: {
            try {
                root.allEmojis = JSON.parse(dataFile.text())
            } catch (e) {
                console.warn("emoji: failed to parse data", e)
                root.allEmojis = []
            }
            root.refresh()
        }
        onLoadFailed: console.warn("emoji: failed to load data")
    }

    Flickable {
        id: categoryBar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 28
        contentWidth: categoryRow.width
        contentHeight: height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Row {
            id: categoryRow
            spacing: 4

            Repeater {
                model: root.categories

                delegate: Rectangle {
                    required property var modelData
                    required property int index

                    readonly property bool active: index === root.category && root.query.trim() === ""

                    width: categoryLabel.implicitWidth + 16
                    height: 26
                    radius: 13
                    color: active
                        ? Theme.surfaceActiveFillLauncher(Theme.glassAccentLauncher)
                        : (categoryMa.containsMouse
                            ? Theme.surfaceHoverLauncher(Theme.glassAccentLauncher)
                            : "transparent")
                    border.width: Theme.surfaceBorderWidth
                    border.color: active
                        ? Theme.surfaceActiveBorderLauncher(Theme.glassAccentLauncher)
                        : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }

                    AppText {
                        id: categoryLabel
                        anchors.centerIn: parent
                        text: modelData.label
                        color: parent.active ? Theme.inkSecCont : Theme.inkSurfVar
                        font.pixelSize: 10
                        font.weight: parent.active ? Font.DemiBold : Font.Medium
                    }

                    MouseArea {
                        id: categoryMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.category = index
                            LauncherService.query = ""
                            root.refresh()
                        }
                    }
                }
            }
        }
    }

    GridView {
        id: grid
        anchors.top: categoryBar.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        cellWidth: 38
        cellHeight: 38
        model: root.filtered
        clip: true
        currentIndex: root.currentIndex
        onCurrentIndexChanged: {
            if (root.currentIndex !== currentIndex)
                root.currentIndex = currentIndex
        }

        delegate: Rectangle {
            required property var modelData
            required property int index

            width: grid.cellWidth
            height: grid.cellHeight
            radius: 8
            color: index === root.currentIndex
                ? Theme.surfaceActiveFillLauncher(Theme.glassAccentLauncher)
                : (cellMa.containsMouse
                    ? Theme.surfaceHoverLauncher(Theme.glassAccentLauncher)
                    : "transparent")
            Behavior on color { ColorAnimation { duration: 100 } }

            Text {
                anchors.centerIn: parent
                text: modelData.e
                font.family: "Noto Color Emoji"
                font.pixelSize: 22
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            MouseArea {
                id: cellMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.pick(modelData)
                onEntered: {
                    root.currentIndex = index
                    root.showTip(modelData.n, cellMa)
                }
                onExited: root.hideTip(modelData.n)
            }
        }
    }

    AppText {
        anchors.centerIn: grid
        width: grid.width - 24
        visible: dataFile.loaded && root.filtered.length === 0
        text: root.query.trim() !== ""
            ? "No emojis found"
            : (root.category === 0 ? "No recent emojis" : "No emojis")
        color: Theme.inkSurfVar
        font.pixelSize: 12
        horizontalAlignment: Text.AlignHCenter
        opacity: 0.65
    }

    Rectangle {
        id: tooltip
        visible: root.hoverName !== ""
        z: 100
        x: Math.max(8, Math.min(root.width - width - 8,
            root.hoverX - width / 2))
        y: Math.max(4, root.hoverY - height - 6)
        width: tipText.implicitWidth + 16
        height: 22
        radius: 7
        color: Theme.panelShade
        border.width: 1
        border.color: Theme.alpha(Theme.outline, 0.35)

        AppText {
            id: tipText
            anchors.centerIn: parent
            text: root.hoverName
            color: Theme.inkSurf
            font.pixelSize: 10
        }
    }
}

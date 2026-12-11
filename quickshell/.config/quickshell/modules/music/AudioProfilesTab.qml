import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../core"
import "../../services"
import "../../components"

// Pestaña Audio compacta: selectores de salida/entrada + chips de perfil.
// La estructura de datos sigue viniendo normalizada por AudioBackend.
Item {
    id: root

    property int selectedCardIndex: 0

    readonly property var cards: AudioBackend.cards
    readonly property var card: cards.length > 0
        ? cards[Math.max(0, Math.min(root.selectedCardIndex, cards.length - 1))]
        : null

    readonly property var outputOptions: root.available(root.card ? root.card.outputs : [])
    readonly property var inputOptions: root.available(root.card ? root.card.inputs : [])
    readonly property var profileOptions: root.available(root.card ? root.card.profileOptions : [])

    readonly property int activeOutputIndex: root.activeIndex(root.outputOptions)
    readonly property int activeInputIndex: root.activeIndex(root.inputOptions)

    readonly property string capabilityBadge: {
        if (!root.card)
            return ""
        if (root.card.capabilities.hasSeparateIOProfiles)
            return "Output/Input"
        if (root.card.capabilities.hasDuplexProfiles)
            return "Duplex"
        if (root.card.capabilities.usesRoutes)
            return "Routes"
        return ""
    }

    function available(options) {
        var result = []
        for (var i = 0; i < options.length; i++) {
            if (options[i].available !== "no")
                result.push(options[i])
        }
        return result
    }

    function activeIndex(options) {
        for (var i = 0; i < options.length; i++) {
            if (options[i].active)
                return i
        }
        return -1
    }

    function syncSelectors() {
        if (outputCombo)
            outputCombo.currentIndex = root.activeOutputIndex
        if (inputCombo)
            inputCombo.currentIndex = root.activeInputIndex
    }

    onVisibleChanged: {
        if (visible) {
            AudioBackend.refresh()
            Qt.callLater(root.syncSelectors)
        }
    }

    onCardsChanged: {
        if (root.selectedCardIndex >= root.cards.length)
            root.selectedCardIndex = Math.max(0, root.cards.length - 1)
        Qt.callLater(root.syncSelectors)
    }

    onSelectedCardIndexChanged: Qt.callLater(root.syncSelectors)

    Connections {
        target: AudioBackend
        function onUpdated() { Qt.callLater(root.syncSelectors) }
    }

    Component.onCompleted: Qt.callLater(root.syncSelectors)

    Timer {
        interval: 5000
        repeat: true
        running: root.visible && !AudioBackend.busy
        onTriggered: AudioBackend.refresh()
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.surfaceFillFor(Theme.glassAccentAudio)
        border.width: Theme.containerBorderWidth
        border.color: Theme.surfaceContainerBorderFor(Theme.glassAccentAudio)

        SurfaceHighlight { cornerRadius: parent.radius }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 8

        // Selector de tarjeta (solo con varias tarjetas).
        RowLayout {
            Layout.fillWidth: true
            visible: root.cards.length > 1
            spacing: 8

            AppText {
                text: "Card"
                color: Theme.inkSurfVar
                font.pixelSize: 10
            }

            MiniComboBox {
                Layout.fillWidth: true
                compact: true
                displayWidth: 400
                model: root.cards.map(function (item) {
                    return item.nick !== "" ? item.nick : item.description
                })
                currentIndex: root.selectedCardIndex
                onActivated: index => {
                    root.selectedCardIndex = index
                    Qt.callLater(root.syncSelectors)
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ScrollView {
                id: scroll
                anchors.fill: parent
                contentWidth: availableWidth
                clip: true

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 3

                    contentItem: Rectangle {
                        implicitWidth: 3
                        radius: 2
                        color: Theme.alpha(Theme.primary, 0.45)
                    }

                    background: Item { }
                }

                Column {
                    width: scroll.availableWidth
                    spacing: 10

                    // Error
                    Rectangle {
                        visible: AudioBackend.error !== ""
                        width: parent.width
                        height: errorText.implicitHeight + 14
                        radius: 12
                        color: Theme.glassMode ? Theme.surfaceOverlay(Theme.errContainer, 0.35) : Theme.errContainer
                        border.width: Theme.containerBorderWidth
                        border.color: Theme.glassMode ? Theme.surfaceOverlay(Theme.err, 0.35) : Theme.surfaceContainerBorderError()

                        AppText {
                            id: errorText
                            anchors.fill: parent
                            anchors.margins: 6
                            text: AudioBackend.error
                            color: Theme.softError
                            font.pixelSize: 10
                            wrapMode: Text.WordWrap
                        }
                    }

                    // Cabecera de tarjeta + refrescar
                    Column {
                        width: parent.width
                        spacing: 2
                        visible: root.card !== null

                        RowLayout {
                            width: parent.width
                            spacing: 8

                            SvgIcon {
                                source: AppPaths.iconsDir + "volume.svg"
                                size: 16
                                tint: Theme.primary
                            }

                            AppText {
                                Layout.fillWidth: true
                                text: root.card ? root.card.description : ""
                                color: Theme.inkSurf
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Rectangle {
                                visible: root.capabilityBadge !== ""
                                Layout.preferredHeight: 18
                                Layout.preferredWidth: capText.implicitWidth + 14
                                radius: 9
                                color: Theme.glassMode ? Theme.surfaceOverlay(Theme.secondary, 0.16) : Theme.surfaceContainer

                                AppText {
                                    id: capText
                                    anchors.centerIn: parent
                                    text: root.capabilityBadge
                                    color: Theme.softSecondary
                                    font.pixelSize: 9
                                    font.weight: Font.DemiBold
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 26
                                radius: 13
                                color: refreshMa.containsMouse
                                    ? Theme.alpha(Theme.inkSurf, 0.08)
                                    : "transparent"

                                Behavior on color { ColorAnimation { duration: 120 } }

                                SvgIcon {
                                    id: refreshIcon
                                    anchors.centerIn: parent
                                    source: AppPaths.iconsDir + "refresh.svg"
                                    size: 14
                                    tint: AudioBackend.busy ? Theme.primary : Theme.inkSurfVar
                                }

                                RotationAnimation {
                                    target: refreshIcon
                                    property: "rotation"
                                    running: AudioBackend.busy
                                    from: 0
                                    to: 360
                                    duration: 900
                                    loops: Animation.Infinite
                                }

                                MouseArea {
                                    id: refreshMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !AudioBackend.busy
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: AudioBackend.refresh()
                                }
                            }
                        }

                        AppText {
                            width: parent.width
                            text: root.card
                                ? ((root.card.nick !== "" ? root.card.nick + " · " : "") +
                                   (root.card.activeProfile
                                        ? (root.card.activeProfile.shortLabel ||
                                           root.card.activeProfile.label)
                                        : ""))
                                : ""
                            color: Theme.inkSurfVar
                            font.pixelSize: 10
                            opacity: 0.76
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }

                    // Salida
                    RowLayout {
                        width: parent.width
                        visible: root.outputOptions.length > 0
                        spacing: 10

                        AppText {
                            Layout.preferredWidth: 50
                            text: "Output"
                            color: Theme.inkSurfVar
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }

                        MiniComboBox {
                            id: outputCombo
                            Layout.fillWidth: true
                            compact: true
                            displayWidth: 400
                            placeholder: "Select"
                            model: root.outputOptions.map(function (option) {
                                return option.label
                            })
                            onActivated: index => {
                                if (index >= 0 && index < root.outputOptions.length)
                                    AudioBackend.select(root.outputOptions[index])
                            }
                            onModelChanged: Qt.callLater(root.syncSelectors)
                        }
                    }

                    // Entrada
                    RowLayout {
                        width: parent.width
                        visible: root.inputOptions.length > 0
                        spacing: 10

                        AppText {
                            Layout.preferredWidth: 50
                            text: "Input"
                            color: Theme.inkSurfVar
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }

                        MiniComboBox {
                            id: inputCombo
                            Layout.fillWidth: true
                            compact: true
                            displayWidth: 400
                            placeholder: "Select"
                            model: root.inputOptions.map(function (option) {
                                return option.label
                            })
                            onActivated: index => {
                                if (index >= 0 && index < root.inputOptions.length)
                                    AudioBackend.select(root.inputOptions[index])
                            }
                            onModelChanged: Qt.callLater(root.syncSelectors)
                        }
                    }

                    // Perfiles de tarjeta
                    Column {
                        width: parent.width
                        spacing: 6
                        visible: root.profileOptions.length > 0

                        AppText {
                            text: "Profile"
                            color: Theme.inkSurfVar
                            font.pixelSize: 10
                        }

                        Flow {
                            width: parent.width
                            spacing: 8

                            Repeater {
                                model: root.profileOptions

                                Rectangle {
                                    required property var modelData

                                    height: 30
                                    width: chipText.implicitWidth + 18
                                    radius: 15
                                    color: modelData.active
                                        ? (Theme.glassMode
                                            ? Theme.surfaceOverlay(Theme.primaryContainer, 0.70)
                                            : Theme.secondaryContainer)
                                        : (Theme.glassMode
                                            ? (chipMa.containsMouse
                                                ? Theme.surfaceOverlay(Theme.surfaceVariant, 0.70)
                                                : Theme.surfaceOverlay(Theme.surfaceVariant, 0.42))
                                            : (chipMa.containsMouse
                                                ? Theme.hoverOn(Theme.surfaceContainerHighest)
                                                : Theme.surfaceContainerHighest))
                                    border.width: Theme.containerBorderWidth
                                    border.color: Theme.glassMode
                                        ? (modelData.active
                                            ? Theme.surfaceOverlay(Theme.primary, 0.40)
                                            : Theme.surfaceOverlay(Theme.outline, 0.14))
                                        : Theme.outlineVariant
                                    opacity: AudioBackend.busy ? 0.65 : 1

                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Behavior on opacity { NumberAnimation { duration: 120 } }

                                    AppText {
                                        id: chipText
                                        anchors.centerIn: parent
                                        text: modelData.shortLabel || modelData.label
                                        color: modelData.active && !Theme.glassMode ? Theme.inkSecCont : (modelData.active ? Theme.inkSurf : Theme.inkSurfVar)
                                        font.pixelSize: 10
                                        font.weight: modelData.active
                                            ? Font.DemiBold : Font.Medium
                                    }

                                    MouseArea {
                                        id: chipMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: !modelData.active && !AudioBackend.busy
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: AudioBackend.select(modelData)
                                    }
                                }
                            }
                        }
                    }

                    // Vacío / cargando
                    Column {
                        width: parent.width
                        topPadding: 14
                        spacing: 8
                        visible: root.cards.length === 0

                        SvgIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            source: AppPaths.iconsDir + "volume.svg"
                            size: 28
                            tint: Theme.inkSurfVar
                            opacity: 0.3
                        }

                        AppText {
                            width: parent.width
                            text: AudioBackend.loading
                                ? "Loading audio…"
                                : "No audio cards found"
                            color: Theme.inkSurfVar
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            horizontalAlignment: Text.AlignHCenter
                        }

                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: refreshRow.implicitWidth
                            height: refreshRow.implicitHeight
                            visible: !AudioBackend.loading

                            RowLayout {
                                id: refreshRow
                                anchors.fill: parent
                                spacing: 5

                                SvgIcon {
                                    Layout.alignment: Qt.AlignVCenter
                                    source: AppPaths.iconsDir + "refresh.svg"
                                    size: 12
                                    tint: Theme.softPrimary
                                }

                                AppText {
                                    Layout.alignment: Qt.AlignVCenter
                                    text: "Refresh"
                                    color: Theme.softPrimary
                                    font.pixelSize: 10
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: AudioBackend.refresh()
                            }
                        }
                    }

                    // Sin opciones disponibles
                    AppText {
                        width: parent.width
                        visible: root.card !== null &&
                                 root.outputOptions.length === 0 &&
                                 root.inputOptions.length === 0 &&
                                 root.profileOptions.length === 0
                        text: "No available options. Connect a device or press refresh."
                        color: Theme.inkSurfVar
                        font.pixelSize: 10
                        opacity: 0.7
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }
}

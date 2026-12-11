pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../core"
import "../../services"
import "../../components"
import "../../components/shell"

// Panel del asistente sobre el shell compartido de morph derecho.
RightMorphPanel {
    id: panel

    open: AssistantService.panelOpen
    popupId: PopupManager.assistantId
    panelNamespace: "flare_assistant"
    panelWidth: 414
    panelHeight: panel.desiredHeight
    panelMaxHeight: panel.translatorHeight

    property int currentTab: 0
    property bool translatorLoaded: false
    readonly property color assistantAccent: Theme.glassAccentAssistant
    readonly property color translatorAccent: Theme.glassAccentTranslator
    // The tab uses a softer primary than the translator's tertiary content.
    readonly property color translatorTabAccent: Theme.primary

    panelColor: Theme.surfacePanelFor(panel.assistantAccent)

    readonly property int headerH: 40
    readonly property int assistantHeight: 240
    readonly property int translatorHeight: Math.min(500,
        Math.max(320, (screen ? screen.height : 1080) - 90))
    readonly property int desiredHeight: panel.currentTab === 1
        ? panel.translatorHeight : panel.assistantHeight

    Connections {
        target: AssistantService
        function onShowTranslatorRequested(text) {
            panel.currentTab = 1
        }
        function onPanelOpenChanged() {
            if (!AssistantService.panelOpen && translatorLoader.item)
                translatorLoader.item.closeDropdowns()
        }
    }

    onCurrentTabChanged: {
        if (panel.currentTab === 1)
            panel.translatorLoaded = true
        if (panel.currentTab === 0 && translatorLoader.item)
            translatorLoader.item.closeDropdowns()
    }

    Item {
        anchors.fill: parent

        Item {
            id: header
            width: parent.width
            height: panel.headerH

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 8

                Rectangle {
                    id: assistantTab
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    Layout.alignment: Qt.AlignVCenter
                    radius: 8
                    color: "transparent"

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        opacity: panel.currentTab === 0 ? 0 : 1
                        color: Theme.surfaceControlFillAssistant(panel.assistantAccent)
                        border.width: Theme.surfaceBorderWidth
                        border.color: Theme.surfaceControlBorderAssistant(panel.assistantAccent)
                        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        SurfaceHighlight { cornerRadius: parent.radius; strength: Theme.glassHighlight }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Theme.surfaceActiveFillAssistant(panel.assistantAccent)
                        border.width: Theme.surfaceBorderWidth
                        border.color: Theme.surfaceActiveBorderAssistant(panel.assistantAccent)
                        opacity: panel.currentTab === 0 ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Theme.surfaceHoverAssistant(panel.assistantAccent)
                        opacity: assistantTabMa.containsMouse && panel.currentTab !== 0 ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6

                        SvgIcon {
                            source: AppPaths.iconsDir + "ai.svg"
                            size: 15
                            tint: panel.currentTab === 0 ? panel.assistantAccent : Theme.inkSurfVar
                        }

                        AppText {
                            text: "Assistant"
                            color: panel.currentTab === 0 ? Theme.inkSurf : Theme.inkSurfVar
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        id: assistantTabMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.currentTab = 0
                    }
                }

                Rectangle {
                    id: translatorTab
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    Layout.alignment: Qt.AlignVCenter
                    radius: 8
                    color: "transparent"

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        opacity: panel.currentTab === 1 ? 0 : 1
                        color: Theme.surfaceControlFillAssistant(panel.translatorTabAccent)
                        border.width: Theme.surfaceBorderWidth
                        border.color: Theme.surfaceControlBorderAssistant(panel.translatorTabAccent)
                        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        SurfaceHighlight { cornerRadius: parent.radius; strength: Theme.glassHighlight }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Theme.glassMode
                            ? Theme.surfaceActiveFillAssistant(panel.translatorTabAccent)
                            : Theme.mix(Theme.surfaceContainerHigh,
                                        panel.translatorTabAccent,
                                        Theme.isLight ? 0.12 : 0.15)
                        border.width: Theme.surfaceBorderWidth
                        border.color: Theme.glassMode
                            ? Theme.surfaceActiveBorderAssistant(panel.translatorTabAccent)
                            : Theme.outlineVariant
                        opacity: panel.currentTab === 1 ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Theme.surfaceHoverAssistant(panel.translatorAccent)
                        opacity: translatorTabMa.containsMouse && panel.currentTab !== 1 ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6

                        SvgIcon {
                            source: AppPaths.iconsDir + "translate.svg"
                            size: 15
                            tint: panel.currentTab === 1 ? panel.translatorTabAccent : Theme.inkSurfVar
                        }

                        AppText {
                            text: "Translator"
                            color: panel.currentTab === 1 ? Theme.inkSurf : Theme.inkSurfVar
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        id: translatorTabMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.currentTab = 1
                    }
                }

            }
        }

        Item {
            id: content
            anchors.top: header.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            clip: true

            Item {
                id: assistantWrap
                anchors.fill: parent
                visible: panel.currentTab === 0 || assistantWrap.opacity > 0.01
                enabled: panel.currentTab === 0
                opacity: panel.currentTab === 0 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

                AssistantTab {
                    anchors.fill: parent
                }
            }

            Item {
                id: translatorWrap
                anchors.fill: parent
                visible: panel.currentTab === 1 || translatorWrap.opacity > 0.01
                enabled: panel.currentTab === 1
                opacity: panel.currentTab === 1 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

                Loader {
                    id: translatorLoader
                    anchors.fill: parent
                    active: panel.translatorLoaded
                    sourceComponent: TranslatorTab {
                        anchors.fill: parent
                    }
                }
            }
        }
    }
}

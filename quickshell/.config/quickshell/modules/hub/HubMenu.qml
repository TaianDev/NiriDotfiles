import QtQuick
import QtQuick.Layouts
import "../../core"
import "../../services"
import "../../components"
import "../../components/shell"
import "."

// Menú unificado: Home / Date / Task, sobre el MorphMenu (forma cóncava + morph).
MorphMenu {
    id: hub

    property var hostWindow: null
    property var defaultAnchor: null
    property var anchorItem: null
    property bool isOpened: false
    // Bitmask of sections already instantiated. Home (0) is always loaded;
    // the rest are created on first access and kept for their local state.
    property int loadedSections: 1

    open: hub.isOpened
    screen: hub.hostWindow ? hub.hostWindow.screen : null
    anchorBottom: 0
    concaveTop: 14
    cornerBottom: 20

    readonly property int section: HubService.section

    onSectionChanged: if (section >= 0) hub.loadedSections |= (1 << section)

    expandedWidth: hub.section === 0 ? 720
        : hub.section === 1 ? 640
        : hub.section === 2 ? 900 : 860
    expandedHeight: hub.section === 0 ? 380
        : hub.section === 1 ? (dateLoader.item ? dateLoader.item.contentHeight + 74 : 494)
        : hub.section === 2 ? 460 : 480
    onRequestClose: HubService.close()

    // El hub siempre nace y queda centrado en la barra principal.
    function syncAnchor() {
        if (!hub.hostWindow) {
            hub.collapsedRect = Qt.rect(0, 0, 0, 0)
            return
        }
        const barW = hub.hostWindow.width
        hub.collapsedRect = Qt.rect(barW / 2 - 60, 0, 120, 28)
    }

    // Ruteo de teclado del Timer (sub-pestaña de Date) hacia su TimerTab.
    function handleDateTabKey(event) {
        if (hub.section === 1 && dateLoader.item)
            dateLoader.item.handleKey(event)
    }

    Connections {
        target: HubService
        function onOpenRequested(section, anchorItem) {
            if (hub.hostWindow && !hub.hostWindow.isPrimary)
                return
            hub.anchorItem = anchorItem
            hub.syncAnchor()
            hub.isOpened = true
        }
        function onCloseRequested() {
            hub.isOpened = false
        }
    }

    PopupEscCapture {
        active: hub.isOpened
        popupId: HubService.id

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12

            HubTabs {
                Layout.fillWidth: true
                current: hub.section
                onSectionSelected: section => HubService.section = section
                onCloseRequested: HubService.close()
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Item {
                    id: homeWrap
                    anchors.fill: parent
                    visible: hub.isOpened && (hub.section === 0 || homeWrap.opacity > 0.01)
                    enabled: hub.section === 0
                    opacity: hub.section === 0 ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    HomeSection {
                        anchors.fill: parent
                        visible: homeWrap.visible
                    }
                }

                Item {
                    id: dateWrap
                    anchors.fill: parent
                    visible: hub.isOpened && (hub.section === 1 || dateWrap.opacity > 0.01)
                    enabled: hub.section === 1
                    opacity: hub.section === 1 ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    Loader {
                        id: dateLoader
                        anchors.fill: parent
                        active: (hub.loadedSections & 2) !== 0
                        sourceComponent: DateSection {
                            anchors.fill: parent
                            visible: dateWrap.visible
                            widgetRef: hub.dateWidgetRef
                        }
                    }
                }

                Item {
                    id: taskWrap
                    anchors.fill: parent
                    visible: hub.isOpened && (hub.section === 2 || taskWrap.opacity > 0.01)
                    enabled: hub.section === 2
                    opacity: hub.section === 2 ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    Loader {
                        id: taskLoader
                        anchors.fill: parent
                        active: (hub.loadedSections & 4) !== 0
                        sourceComponent: TaskSection {
                            anchors.fill: parent
                            visible: taskWrap.visible
                        }
                    }
                }

                Item {
                    id: settingsWrap
                    anchors.fill: parent
                    visible: hub.isOpened && (hub.section === 3 || settingsWrap.opacity > 0.01)
                    enabled: hub.section === 3
                    opacity: hub.section === 3 ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    Loader {
                        id: settingsLoader
                        anchors.fill: parent
                        active: (hub.loadedSections & 8) !== 0
                        sourceComponent: SettingsSection {
                            anchors.fill: parent
                            visible: settingsWrap.visible
                        }
                    }
                }
            }
        }
    }

    // Referencia al DateWidget dueño del estado de timer/stopwatch.
    property var dateWidgetRef: null
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../core"
import "../../services"
import "../../components"
import "../../components/shell"
import "."

// Menú independiente de música: mismo panel cóncavo y morph que el hub, pero
// anclado a la píldora de música de la barra.
MorphMenu {
    id: menu

    property var hostWindow: null
    property var widgetRef: null
    property int tab: 0
    // Media (0) is always loaded; Audio (1) on first access.
    property int loadedTabs: 1

    onTabChanged: menu.loadedTabs |= (1 << menu.tab)

    open: menu.widgetRef ? menu.widgetRef.isOpened : false
    screen: menu.hostWindow ? menu.hostWindow.screen : null
    anchorBottom: 0
    concaveTop: 12
    cornerBottom: 16

    expandedWidth: {
        var screenW = menu.screen ? menu.screen.width : 900
        var desired = menu.tab === 0 ? 420 : 480
        return Math.max(300, Math.min(desired, screenW - 24))
    }
    expandedHeight: {
        var screenH = menu.screen ? menu.screen.height : 900
        var desired = menu.tab === 0 ? 230 : 280
        return Math.max(210, Math.min(desired, screenH - 110))
    }

    onRequestClose: if (menu.widgetRef) menu.widgetRef.isOpened = false

    // `mapToItem` is not reactive by itself; the transform is referenced so the
    // rect is recalculated when the bar layout settles.
    TransformWatcher {
        id: anchorWatch
        a: menu.hostWindow ? menu.hostWindow.contentItem : null
        b: menu.widgetRef
        commonParent: null
    }

    collapsedRect: {
        anchorWatch.transform
        var widget = menu.widgetRef
        var host = menu.hostWindow
        if (!widget || !host || !host.contentItem)
            return Qt.rect(0, 0, 0, 0)
        var pos = widget.mapToItem(host.contentItem, 0, 0)
        return Qt.rect(Math.round(pos.x), 0, widget.width, widget.height)
    }

    PopupEscCapture {
        active: menu.open
        popupId: PopupManager.musicId

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            MusicTabs {
                Layout.fillWidth: true
                current: menu.tab
                onTabSelected: tab => menu.tab = tab
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // Crossfade entre pestañas. La saliente se desactiva para no
                // recibir clics mientras se desvanece.
                Item {
                    id: mediaWrap
                    anchors.fill: parent
                    visible: menu.open && (menu.tab === 0 || mediaWrap.opacity > 0.01)
                    enabled: menu.tab === 0
                    opacity: menu.tab === 0 ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    MediaTab {
                        anchors.fill: parent
                        visible: mediaWrap.visible
                    }
                }

                Item {
                    id: audioWrap
                    anchors.fill: parent
                    visible: menu.open && (menu.tab === 1 || audioWrap.opacity > 0.01)
                    enabled: menu.tab === 1
                    opacity: menu.tab === 1 ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 170; easing.type: Easing.OutCubic }
                    }

                    Loader {
                        anchors.fill: parent
                        active: (menu.loadedTabs & 2) !== 0
                        sourceComponent: AudioProfilesTab {
                            anchors.fill: parent
                            visible: audioWrap.visible
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../core"
import "../../services"
import "../../utils"
import "../../components"

// Tarjeta B: quién usa el micrófono y la cámara, en dos paneles internos.
Rectangle {
    id: root

    implicitWidth: 196
    implicitHeight: 306
    radius: 12
    color: Theme.surfaceFillPanel(Theme.glassAccentPrivacy)
    border.width: Theme.containerBorderWidth
    border.color: Theme.surfaceContainerBorderPanel(Theme.glassAccentPrivacy)

    SurfaceHighlight { cornerRadius: parent.radius }

    // Activa el polling solo cuando el hub está abierto en la sección Home.
    readonly property bool hubHome: HubService.opened && HubService.section === 0
    readonly property int activeCount: PrivacyService.audio.length + PrivacyService.video.length
    onHubHomeChanged: PrivacyService.active = hubHome
    Component.onCompleted: PrivacyService.active = root.hubHome

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 5

        RowLayout {
            Layout.fillWidth: true
            spacing: 5

            SectionTitle {
                icon: "lock.svg"
                label: "Privacy"
                iconSize: 12
                fontSize: 11
            }

            Item {
                Layout.fillWidth: true

                SvgIcon {
                    anchors.centerIn: parent
                    source: AppPaths.iconsDir + "pin.svg"
                    size: 20
                    tint: Theme.glassAccentPrivacy
                    opacity: 0.72
                }
            }

            AppText {
                text: root.activeCount + " active"
                color: root.activeCount > 0 ? Theme.softPrimary : Theme.inkSurfVar
                opacity: root.activeCount > 0 ? 1.0 : 0.6
                font.pixelSize: 9
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 6

            PrivacyPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                label: "Audio"
                iconName: "mic.svg"
                accent: Theme.primary
                apps: PrivacyService.audio
            }

            PrivacyPanel {
                Layout.fillWidth: true
                Layout.fillHeight: true
                label: "Video"
                iconName: "screenshot.svg"
                accent: Theme.secondary
                apps: PrivacyService.video
            }
        }
    }

    component PrivacyPanel: Rectangle {
        id: panel
        property string label: ""
        property string iconName: ""
        property color accent: Theme.primary
        property var apps: []

        radius: 8
        color: Theme.glassMode ? Theme.surfaceOverlay(panel.accent, 0.06) : Theme.materialTintPanel(panel.accent)
        border.width: Theme.containerBorderWidth
        border.color: Theme.glassMode ? Theme.surfaceOverlay(panel.accent, 0.22) : Theme.materialContainerBorder()

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 6
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 5

                SectionTitle {
                    icon: panel.iconName
                    label: panel.label
                    iconSize: 11
                    fontSize: 11
                }

                Item { Layout.fillWidth: true }

                AppText {
                    visible: panel.apps.length > 0
                    text: String(panel.apps.length)
                    color: Theme.inkSurfVar
                    opacity: 0.65
                    font.pixelSize: 9
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Flickable {
                    id: flick
                    anchors.fill: parent
                    visible: panel.apps.length > 0
                    clip: true
                    contentWidth: width
                    contentHeight: appColumn.height
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: appColumn
                        width: flick.width
                        spacing: 4

                        Repeater {
                            model: panel.apps

                            AppPill {
                                required property var modelData
                                width: appColumn.width
                                name: modelData.name
                                binary: modelData.binary
                                canKill: modelData.pid > 1
                                onKilled: PrivacyService.killPid(modelData.pid)
                            }
                        }
                    }
                }

                AppText {
                    anchors.centerIn: parent
                    visible: panel.apps.length === 0
                    text: "No active apps"
                    color: Theme.inkSurfVar
                    font.pixelSize: 10
                    opacity: 0.6
                }
            }
        }
    }

    // Fila de aplicación: icono + nombre + cerrar.
    component AppPill: Rectangle {
        id: appPill
        property string name: ""
        property string binary: ""
        property bool canKill: true
        signal killed()

        implicitHeight: 24
        radius: 8
        color: Theme.surfaceFillFor(Theme.glassAccentPrivacy)
        border.width: Theme.surfaceBorderWidth
        border.color: Theme.surfaceBorderFor(Theme.glassAccentPrivacy)

        readonly property string iconSource: {
            let e = null
            try { e = DesktopEntries.heuristicLookup(appPill.name) } catch (x) {}
            if ((!e || !e.icon) && appPill.binary !== "") {
                try { e = DesktopEntries.byId(appPill.binary) } catch (x) {}
            }
            if (e && e.icon) {
                const p = Quickshell.iconPath(e.icon, true)
                if (p && p !== "")
                    return p
            }
            const byName = IconResolver.resolveThemeIcon((appPill.binary || appPill.name || "").toLowerCase())
            if (byName !== "")
                return byName
            return IconResolver.fallbackAppIcon()
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 4

            Image {
                visible: appPill.iconSource !== ""
                source: appPill.iconSource
                sourceSize: Qt.size(28, 28)
                Layout.preferredWidth: 14
                Layout.preferredHeight: 14
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: true
            }

            AppText {
                Layout.fillWidth: true
                text: appPill.name
                color: Theme.inkSurf
                font.pixelSize: 10
                elide: Text.ElideRight
            }

            AppText {
                visible: appPill.canKill
                text: "✕"
                color: killMa.containsMouse ? Theme.err : Theme.inkSurfVar
                font.pixelSize: 10
                font.bold: true

                MouseArea {
                    id: killMa
                    anchors.fill: parent
                    anchors.margins: -5
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: appPill.killed()
                }
            }
        }
    }
}

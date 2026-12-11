import QtQuick
import QtQuick.Layouts
import "../core"
import "."

// A settings group: SectionTitle pill + a column of SettingRow items.
ColumnLayout {
    id: root

    property string icon: ""
    property string label: ""
    property bool showTitle: true

    default property alias content: inner.data

    spacing: 8

    SectionTitle {
        visible: root.showTitle
        tinted: true
        accent: Theme.settingsAccent
        icon: root.icon
        label: root.label
    }

    ColumnLayout {
        id: inner
        Layout.fillWidth: true
        spacing: 8
    }
}

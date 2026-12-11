import QtQuick
import QtQuick.Controls
import "../core"
import "."

// MiniComboBox — ComboBox compacto con popup Material You (opaco).
ComboBox {
    id: control

    property int displayWidth: 150
    property bool compact: false
    property string placeholder: ""
    property color accent: Theme.primary

    implicitWidth: displayWidth
    implicitHeight: compact ? 30 : 40

    font.family: Theme.fontFamily
    font.pixelSize: compact ? 11 : 12

    contentItem: Text {
        leftPadding: control.compact ? 12 : 14
        rightPadding: control.compact ? 22 : 24
        text: control.currentIndex >= 0
            ? control.displayText
            : (control.placeholder !== "" ? control.placeholder : control.displayText)
        color: Theme.inkSurf
        font: control.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: Text {
        x: control.width - width - (control.compact ? 8 : 12)
        y: control.topPadding + (control.availableHeight - height) / 2
        text: "\u25be"
        color: (!Theme.glassMode && !Theme.isLight) ? Theme.inkSurf : Theme.inkSurfVar
        font.pixelSize: control.compact ? 11 : 12
    }

    background: Rectangle {
        radius: control.compact ? 15 : 20
        color: Theme.dropdownFill(control.accent)
        border.width: Theme.dropdownBorderWidth
        border.color: control.activeFocus
            ? control.accent
            : Theme.dropdownBorder(control.accent)
    }

    delegate: ItemDelegate {
        id: itemDelegate
        width: ListView.view ? ListView.view.width : control.width
        implicitHeight: control.compact ? 30 : 34
        highlighted: control.highlightedIndex === index

        contentItem: Text {
            leftPadding: control.compact ? 12 : 14
            text: modelData
            color: itemDelegate.highlighted ? Theme.inkSecCont : Theme.inkSurf
            font.family: Theme.fontFamily
            font.pixelSize: control.compact ? 11 : 12
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        background: Rectangle {
            radius: 8
            color: itemDelegate.highlighted
                ? Theme.dropdownActiveFill(control.accent)
                : (itemDelegate.hovered ? Theme.dropdownHover(control.accent) : "transparent")
            border.width: itemDelegate.highlighted ? Theme.dropdownBorderWidth : 0
            border.color: Theme.dropdownBorder(control.accent)
        }
    }

    popup: Popup {
        y: control.height + 4
        width: control.width
        implicitHeight: Math.min(contentItem.implicitHeight + 8,
                                 (control.compact ? 30 : 34) * 8 + 8)
        padding: 4

        background: Rectangle {
            radius: control.compact ? 10 : 12
            color: Theme.dropdownFill(control.accent)
            border.width: Theme.dropdownBorderWidth
            border.color: Theme.dropdownBorder(control.accent)
        }
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.highlightedIndex
            boundsBehavior: Flickable.StopAtBounds
            snapMode: ListView.SnapToItem
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        }
        onOpened: contentItem.positionViewAtIndex(control.highlightedIndex, ListView.Center)
    }
}

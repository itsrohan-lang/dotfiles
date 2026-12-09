import Quickshell
import QtQuick

Item {
    id: root
    implicitWidth: layoutLabel.implicitWidth
    implicitHeight: layoutLabel.implicitHeight
    readonly property bool opened: Theme.activePanel === "layout"

    Text {
        id: layoutLabel
        text: "󰕰 " + selector.currentName
        color: root.opened ? Theme.primary : Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.bold: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Theme.togglePanel("layout")
        }
    }

    BarPopup {
        id: popup
        opened: root.opened
        anchorItem: root
        anchorOffsetX: root.width - panelWidth / 2
        panelWidth: 330
        panelHeight: selector.implicitHeight + 32
        onCloseRequested: Theme.closePanels()

        LayoutControl {
            id: selector
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
        }
    }
}

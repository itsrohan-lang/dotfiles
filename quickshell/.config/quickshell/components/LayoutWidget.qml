import Quickshell
import QtQuick

Item {
    id: root
    implicitWidth: layoutLabel.implicitWidth
    implicitHeight: layoutLabel.implicitHeight
    property bool opened: false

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
            onClicked: root.opened = !root.opened
        }
    }

    PopupWindow {
        id: popup
        visible: root.opened
        grabFocus: true
        color: "transparent"
        implicitWidth: panel.width
        implicitHeight: panel.height

        anchor {
            window: root.QsWindow.window
            adjustment: PopupAdjustment.Slide
            gravity: Edges.Bottom | Edges.Right
            onAnchoring: {
                const pos = root.QsWindow.contentItem.mapFromItem(
                    root, root.width - panel.width / 2, root.height + 6
                )
                popup.anchor.rect.x = Math.max(8, pos.x)
                popup.anchor.rect.y = pos.y
            }
        }

        Shortcut {
            sequence: "Escape"
            enabled: root.opened
            onActivated: root.opened = false
        }

        Rectangle {
            id: panel
            width: 330
            height: selector.implicitHeight + 32
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.panelOpacity)
            border.width: 1
            border.color: Theme.border
            opacity: root.opened ? 1 : 0
            scale: root.opened ? 1 : 0.96

            Behavior on opacity {
                NumberAnimation { duration: Theme.animationNormal }
            }
            Behavior on scale {
                NumberAnimation { duration: Theme.animationNormal }
            }

            LayoutControl {
                id: selector
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
            }
        }
    }
}

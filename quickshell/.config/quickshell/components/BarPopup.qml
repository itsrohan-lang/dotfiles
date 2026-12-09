import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: root

    required property Item anchorItem
    property bool opened: false
    property real anchorOffsetX: 0
    property real panelWidth: 340
    property real panelHeight: 300
    property bool animate: true
    signal closeRequested()

    default property alias contentData: panel.data

    anchors.top: true
    anchors.left: true
    anchors.right: true
    anchors.bottom: true
    exclusiveZone: 0
    visible: root.opened
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.opened
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    Shortcut {
        sequence: "Escape"
        enabled: root.opened
        onActivated: root.closeRequested()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    Rectangle {
        id: panel
        x: root.opened
            ? Theme.anchoredPopupX(root.anchorItem, root.anchorOffsetX, width, root.width)
            : 8
        y: 4
        width: root.panelWidth
        height: root.panelHeight
        radius: 0
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.panelOpacity)
        border.width: 1
        border.color: Theme.border
        opacity: !root.animate || root.opened ? 1 : 0
        scale: !root.animate || root.opened ? 1 : 0.96

        Behavior on opacity {
            enabled: root.animate
            NumberAnimation {
                duration: Theme.animationNormal
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            enabled: root.animate
            NumberAnimation {
                duration: Theme.animationNormal
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
        }
    }
}

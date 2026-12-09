import QtQuick

Rectangle {
    id: root

    property bool checked: false
    signal toggled()

    implicitWidth: 38
    implicitHeight: 20
    radius: 0
    color: !enabled ? Theme.muted : (checked ? Theme.cyan : Theme.border)
    opacity: enabled ? 1 : 0.45

    Behavior on color {
        ColorAnimation {
            duration: Theme.animationFast
            easing.type: Easing.OutCubic
        }
    }

    Behavior on opacity {
        NumberAnimation { duration: Theme.animationFast }
    }

    Rectangle {
        width: 16
        height: 16
        radius: 0
        y: 2
        x: root.checked ? root.width - width - 2 : 2
        color: Theme.bg

        Behavior on x {
            NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}

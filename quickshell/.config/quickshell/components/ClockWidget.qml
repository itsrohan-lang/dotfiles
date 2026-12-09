import Quickshell
import QtQuick

Text {
    id: root

    signal clicked()

    property bool active: false

    color: root.active ? Theme.cyan : Theme.blue
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
    font.bold: true
    text: Qt.formatDateTime(clock.date, "ddd, dd  HH:mm")

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    SystemClock {
        id: clock
        enabled: true
        precision: SystemClock.Minutes
    }
}

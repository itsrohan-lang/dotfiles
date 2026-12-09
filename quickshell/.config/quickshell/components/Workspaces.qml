import Quickshell
import Quickshell.Io
import QtQuick

Row {
    id: root
    spacing: Theme.spacing

    // Name of the monitor this bar is on, used to pick the right tag set.
    property string screenName: ""

    property var tags: []

    readonly property bool mangoAvailable: Quickshell.env("MANGO_INSTANCE_SIGNATURE") !== ""

    function tagFor(index) {
        return root.tags.find(t => t.index === index)
    }

    function viewTag(index) {
        Quickshell.execDetached(["mmsg", "dispatch", "view," + index + ",0"])
    }

    function handleTags(line) {
        try {
            const data = JSON.parse(line)
            const monitors = data.all_tags || []
            const monitor = monitors.find(m => m.monitor === root.screenName) ?? monitors[0]
            root.tags = monitor ? monitor.tags : []
        } catch (e) {
            // Ignore malformed lines and keep the previous state.
        }
    }

    // Live stream of tag state (active / urgent / client counts).
    Process {
        id: watchProc
        running: root.mangoAvailable
        command: ["mmsg", "watch", "all-tags"]

        stdout: SplitParser {
            onRead: line => root.handleTags(line)
        }

        onExited: restartTimer.start()
    }

    Timer {
        id: restartTimer
        interval: 1000
        onTriggered: {
            if (root.mangoAvailable)
                watchProc.running = true
        }
    }

    Repeater {
        model: 9

        delegate: Text {
            id: tagLabel
            required property int index

            readonly property var tag: root.tagFor(tagLabel.index + 1)
            readonly property bool active: tag?.is_active ?? false
            readonly property bool occupied: (tag?.client_count ?? 0) > 0
            readonly property bool urgent: tag?.is_urgent ?? false

            text: tagLabel.index + 1
            color: urgent ? Theme.red : (active ? Theme.cyan : (occupied ? Theme.blue : Theme.muted))
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: active

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.viewTag(tagLabel.index + 1)
            }
        }
    }
}

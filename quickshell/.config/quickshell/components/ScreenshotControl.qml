import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    width: parent ? parent.width : 0
    spacing: 10

    property bool available: false
    property bool taking: false
    property string message: ""
    signal captureRequested()

    function detect() {
        detectProc.running = true
    }

    function takeArea() {
        if (!root.available || root.taking)
            return
        root.taking = true
        root.message = "Select an area…"
        root.captureRequested()
        launchTimer.start()
    }

    Component.onCompleted: detect()

    Process {
        id: detectProc
        command: ["sh", "-c", "command -v grim >/dev/null && command -v slurp >/dev/null"]
        onExited: function(code) {
            root.available = (code === 0)
        }
    }

    Timer {
        id: launchTimer
        interval: 250
        onTriggered: {
            shotProc.startDetached()
            resetState.start()
        }
    }

    Timer {
        id: resetState
        interval: 1500
        onTriggered: {
            root.taking = false
            root.message = "Select an area or press Escape"
            clearMessage.start()
        }
    }

    Process {
        id: shotProc
        command: [
            "sh", "-c",
            "mkdir -p \"$HOME/Pictures/Screenshots\"; geometry=$(slurp -b '#00000020' -c '#ffffff' -s '#ffffff18' -w 2 -d); [ -n \"$geometry\" ] && grim -g \"$geometry\" \"$HOME/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png\""
        ]
    }

    Timer {
        id: clearMessage
        interval: 2500
        onTriggered: root.message = ""
    }

    Text {
        text: "󰹑"
        color: root.available ? Theme.cyan : Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 16
    }

    Column {
        Layout.fillWidth: true
        spacing: 1

        Text {
            text: "Screenshot"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.bold: true
        }

        Text {
            text: root.message || (root.available ? "Capture selected area" : "Install grim and slurp")
            color: root.available ? Theme.muted : Theme.yellow
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }
    }

    Rectangle {
        width: 70
        height: 26
        radius: 0
        color: root.available ? Theme.cyan : Theme.border

        Text {
            anchors.centerIn: parent
            text: root.taking ? "…" : "Select"
            color: root.available ? Theme.bg : Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 10
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.available && !root.taking
            cursorShape: Qt.PointingHandCursor
            onClicked: root.takeArea()
        }
    }
}

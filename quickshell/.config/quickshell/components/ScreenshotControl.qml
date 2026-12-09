import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    width: parent ? parent.width : 0
    spacing: 8

    property bool grimAvailable: false
    property bool slurpAvailable: false
    property bool taking: false
    property string pendingMode: "area"
    property string message: ""
    signal captureRequested()

    function detect() {
        detectProc.running = true
    }

    function take(mode) {
        if (root.taking)
            return
        if (mode === "full" && !root.grimAvailable)
            return
        if (mode === "area" && (!root.grimAvailable || !root.slurpAvailable))
            return

        root.pendingMode = mode
        root.taking = true
        root.message = mode === "full" ? "Capturing screen…" : "Select an area…"
        root.captureRequested()
        launchTimer.start()
    }

    Component.onCompleted: detect()

    Process {
        id: detectProc
        command: [
            "sh", "-c",
            "printf '%s %s' $(command -v grim >/dev/null 2>&1 && echo 1 || echo 0) $(command -v slurp >/dev/null 2>&1 && echo 1 || echo 0)"
        ]
        stdout: StdioCollector {
            id: detectOut
            onStreamFinished: {
                const parts = detectOut.text.trim().split(/\s+/)
                root.grimAvailable = parts[0] === "1"
                root.slurpAvailable = parts[1] === "1"
            }
        }
    }

    Timer {
        id: launchTimer
        interval: 250
        onTriggered: {
            shotProc.command = [Theme.quickshellDir + "/screenshot.sh", root.pendingMode]
            shotProc.startDetached()
            resetState.start()
        }
    }

    Timer {
        id: resetState
        interval: 1500
        onTriggered: {
            root.taking = false
            root.message = root.pendingMode === "full"
                ? "Saved to Pictures/Screenshots"
                : "Select an area or press Escape"
            clearMessage.start()
        }
    }

    Process {
        id: shotProc
    }

    Timer {
        id: clearMessage
        interval: 2500
        onTriggered: root.message = ""
    }

    Text {
        text: "󰹑"
        color: root.grimAvailable ? Theme.cyan : Theme.muted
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
            text: root.message || (root.grimAvailable ? "Full screen or area" : "Install grim (and slurp)")
            color: root.grimAvailable ? Theme.muted : Theme.yellow
            font.family: Theme.fontFamily
            font.pixelSize: 11
            elide: Text.ElideRight
            width: parent.width
        }
    }

    Repeater {
        model: [
            { mode: "full", label: "Full", enabled: root.grimAvailable },
            { mode: "area", label: "Area", enabled: root.grimAvailable && root.slurpAvailable }
        ]

        Rectangle {
            required property var modelData
            width: 52
            height: 26
            radius: 0
            color: modelData.enabled ? Theme.cyan : Theme.border

            Text {
                anchors.centerIn: parent
                text: root.taking && root.pendingMode === modelData.mode ? "…" : modelData.label
                color: modelData.enabled ? Theme.bg : Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }

            MouseArea {
                anchors.fill: parent
                enabled: modelData.enabled && !root.taking
                cursorShape: Qt.PointingHandCursor
                onClicked: root.take(modelData.mode)
            }
        }
    }
}

import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root

    property bool opened: false
    property bool testing: false
    property string status: "Ready to test"
    property real downloadMbps: 0
    property real uploadMbps: 0

    anchors.top: true
    anchors.left: true
    anchors.right: true
    anchors.bottom: true
    exclusiveZone: 0
    visible: root.opened
    color: Theme.bg
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.opened
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    function startTest() {
        if (root.testing)
            return
        root.downloadMbps = 0
        root.uploadMbps = 0
        root.status = "Connecting to Cloudflare…"
        root.testing = true
        testProc.running = true
    }

    function handleEvent(line) {
        var event
        try {
            event = JSON.parse(line)
        } catch (error) {
            root.status = "Could not read the speed test response."
            return
        }

        if (event.event === "status") {
            root.status = event.message
        } else if (event.event === "progress") {
            var rate = Number(event.mbps) || 0
            var percent = Math.round((Number(event.progress) || 0) * 100)
            if (event.phase === "download")
                root.downloadMbps = rate
            else
                root.uploadMbps = rate
            root.status = (event.phase === "download" ? "Downloading" : "Uploading")
                + " · " + percent + "%"
        } else if (event.event === "result") {
            if (event.phase === "download")
                root.downloadMbps = Number(event.mbps) || 0
            else
                root.uploadMbps = Number(event.mbps) || 0
        } else if (event.event === "done") {
            root.downloadMbps = Number(event.downloadMbps) || 0
            root.uploadMbps = Number(event.uploadMbps) || 0
            root.testing = false
            root.status = "Test complete"
        } else if (event.event === "error") {
            root.testing = false
            root.status = "Speed test failed: " + event.message
        }
    }

    function closeTest() {
        if (root.testing) {
            testProc.running = false
            root.testing = false
            root.status = "Test cancelled"
        }
        root.opened = false
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.opened
        onActivated: root.closeTest()
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bg

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.max(24, Math.min(parent.width, parent.height) * 0.06)
            spacing: 24

            RowLayout {
                Layout.fillWidth: true

                Column {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        text: "Internet speed test"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 22
                        font.bold: true
                    }

                    Text {
                        text: "Cloudflare · about 33 MB of test data"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                Text {
                    text: "×"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 24

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -8
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.closeTest()
                    }
                }
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 20

                Speedometer {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    title: "DOWNLOAD"
                    value: root.downloadMbps
                    accent: Theme.cyan
                }

                Speedometer {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    title: "UPLOAD"
                    value: root.uploadMbps
                    accent: Theme.green
                }
            }

            Item { Layout.fillHeight: true }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.status
                color: root.status.startsWith("Speed test failed") ? Theme.red : Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 180
                Layout.preferredHeight: 42
                color: root.testing ? Theme.surface : Theme.cyan
                border.width: root.testing ? 1 : 0
                border.color: Theme.border

                Text {
                    anchors.centerIn: parent
                    text: root.testing ? "Cancel test" : "Start speed test"
                    color: root.testing ? Theme.fg : Theme.bg
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.testing ? root.closeTest() : root.startTest()
                }
            }
        }
    }

    Process {
        id: testProc
        command: ["python3", Theme.quickshellDir + "/internet-speed-test.py"]
        stdout: SplitParser {
            onRead: line => root.handleEvent(line)
        }
        onExited: {
            if (root.testing) {
                root.testing = false
                if (root.status.startsWith("Downloading") || root.status.startsWith("Uploading"))
                    root.status = "Speed test stopped before completing."
            }
        }
    }
}

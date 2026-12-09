import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusiveZone: 0
    implicitHeight: 70
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    property int percent: 0
    property bool shown: false

    function show(value) {
        root.percent = Math.max(0, Math.min(100, Number(value)))
        root.shown = true
        hideTimer.restart()
    }

    function refresh() {
        stateProc.running = false
        stateProc.running = true
    }

    Timer {
        id: hideTimer
        interval: 1400
        onTriggered: root.shown = false
    }

    Process {
        id: stateProc
        command: ["sh", "-c", "if command -v brightnessctl >/dev/null 2>&1; then brightnessctl -m | awk -F, '{gsub(/%/,\"\",$4); print $4}'; else d=$(find /sys/class/backlight -mindepth 1 -maxdepth 1 -type l -print -quit); [ -n \"$d\" ] && awk -v c=\"$(cat \"$d/brightness\")\" -v m=\"$(cat \"$d/max_brightness\")\" 'BEGIN{printf \"%d\", (c/m)*100}'; fi"]
        stdout: StdioCollector {
            id: stateOut
            onStreamFinished: {
                const value = parseInt(stateOut.text.trim())
                if (!isNaN(value))
                    root.show(value)
            }
        }
    }

    Rectangle {
        visible: root.shown
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 18
        width: 280
        height: 42
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 9

            Text {
                text: "󰃠"
                color: Theme.yellow
                font.family: Theme.fontFamily
                font.pixelSize: 16
            }

            Rectangle {
                Layout.fillWidth: true
                height: 7
                color: Theme.border
                Rectangle {
                    width: parent.width * root.percent / 100
                    height: parent.height
                    color: Theme.yellow
                }
            }

            Text {
                text: root.percent + "%"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 11
                Layout.preferredWidth: 45
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Column {
    id: root
    width: parent ? parent.width : 0
    spacing: 8
    visible: present
    height: present ? implicitHeight : 0
    property bool present: false
    property int value: 0
    property int maximum: 100

    function refresh() {
        detectProc.running = false
        detectProc.running = true
        readProc.running = false
        readProc.running = true
    }

    function setValue(next) {
        const percent = Math.max(0, Math.min(100, Math.round(next * 100)))
        writeProc.command = ["sh", "-c",
            "if command -v brightnessctl >/dev/null 2>&1; then brightnessctl -q set \"$1%\" >/dev/null 2>&1; else device=$(find /sys/class/backlight -mindepth 1 -maxdepth 1 -type l -print -quit); [ -n \"$device\" ] || exit 0; max=$(cat \"$device/max_brightness\"); printf '%s' $((percent * max / 100)) > \"$device/brightness\"; fi",
            "sh", percent]
        writeProc.running = true
        root.value = percent
        root.maximum = 100
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: detectProc
        command: ["sh", "-c", "if command -v brightnessctl >/dev/null 2>&1; then brightnessctl -c backlight -l 2>/dev/null | grep -q . && echo yes; else find /sys/class/backlight -mindepth 1 -maxdepth 1 -type l -print -quit; fi"]
        stdout: StdioCollector {
            id: detectOut
            onStreamFinished: root.present = detectOut.text.trim().length > 0
        }
    }

    Process {
        id: readProc
        command: ["sh", "-c", "if command -v brightnessctl >/dev/null 2>&1; then brightnessctl -m 2>/dev/null | awk -F, '{gsub(/%/,\"\",$4); print $4\" 100\"}'; else d=$(find /sys/class/backlight -mindepth 1 -maxdepth 1 -type l -print -quit); [ -n \"$d\" ] && printf '%s %s' \"$(cat \"$d/brightness\")\" \"$(cat \"$d/max_brightness\")\"; fi"]
        stdout: StdioCollector {
            id: readOut
            onStreamFinished: {
                const values = readOut.text.trim().split(/\s+/).map(Number)
                if (values.length >= 2 && values[1] > 0) {
                    root.value = values[0]
                    root.maximum = values[1]
                }
            }
        }
    }

    Process { id: writeProc }

    RowLayout {
        width: root.width
        Text {
            text: "󰃠"
            color: Theme.yellow
            font.family: Theme.fontFamily
            font.pixelSize: 16
        }
        Text {
            text: "Brightness"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 12
            Layout.preferredWidth: 78
        }
        Rectangle {
            id: track
            Layout.fillWidth: true
            height: 6
            color: Theme.border
            Rectangle {
                width: root.maximum > 0 ? track.width * root.value / root.maximum : 0
                height: parent.height
                color: Theme.yellow
            }
            MouseArea {
                anchors.fill: parent
                onPressed: mouse => root.setValue(mouse.x / track.width)
                onPositionChanged: mouse => {
                    if (pressed)
                        root.setValue(mouse.x / track.width)
                }
            }
        }
        Text {
            text: (root.maximum > 0 ? Math.round(100 * root.value / root.maximum) : 0) + "%"
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 11
            Layout.preferredWidth: 38
            horizontalAlignment: Text.AlignRight
        }
    }
}

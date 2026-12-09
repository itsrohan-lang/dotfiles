import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property bool present: false
    property bool opened: false
    property int percent: 0
    property string status: ""
    property string remaining: "Unknown"
    property var activeApps: []
    property bool lowNotified: false

    visible: root.present
    implicitWidth: root.present ? batteryText.implicitWidth : 0
    implicitHeight: batteryText.implicitHeight

    function refresh() {
        detectProc.running = true
        batteryProc.running = true
    }

    function batteryIcon() {
        if (root.status.toLowerCase().includes("charging"))
            return "󰂄"
        if (root.status.toLowerCase().includes("full"))
            return "󰁹"
        if (root.percent <= 10)
            return "󰁺"
        if (root.percent <= 25)
            return "󰁻"
        if (root.percent <= 50)
            return "󰁽"
        if (root.percent <= 75)
            return "󰂀"
        return "󰁹"
    }

    function checkLowBattery() {
        const charging = root.status.toLowerCase().includes("charging")
        if (root.percent <= 15 && !charging && !root.lowNotified) {
            notifyProc.running = true
            root.lowNotified = true
        } else if (root.percent > 20 || charging) {
            root.lowNotified = false
        }
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: detectProc
        command: ["sh", "-c", "ls /sys/class/power_supply/BAT* >/dev/null 2>&1"]
        onExited: function(code) {
            root.present = code === 0
        }
    }

    Process {
        id: batteryProc
        command: [
            "sh", "-c",
            "b=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1); [ -n \"$b\" ] || exit 0; cap=$(cat \"$b/capacity\" 2>/dev/null); status=$(cat \"$b/status\" 2>/dev/null); enow=$(cat \"$b/energy_now\" 2>/dev/null || cat \"$b/charge_now\" 2>/dev/null); pnow=$(cat \"$b/power_now\" 2>/dev/null || cat \"$b/current_now\" 2>/dev/null); printf '%s|%s|%s|%s' \"$cap\" \"$status\" \"$enow\" \"$pnow\""
        ]
        stdout: StdioCollector {
            id: batteryOut
            onStreamFinished: {
                const parts = batteryOut.text.trim().split("|")
                if (parts.length < 4 || !parts[0])
                    return
                root.percent = parseInt(parts[0]) || 0
                root.status = parts[1] || ""
                const energy = parseFloat(parts[2]) || 0
                const power = parseFloat(parts[3]) || 0
                if (power > 0) {
                    const hours = energy / power
                    root.remaining = Math.floor(hours) + "h " + Math.round((hours % 1) * 60) + "m"
                } else {
                    root.remaining = "Calculating…"
                }
                root.checkLowBattery()
            }
        }
    }

    Process {
        id: appsProc
        command: ["sh", "-c", "ps -eo comm=,%cpu= --sort=-%cpu | head -n 6"]
        stdout: StdioCollector {
            id: appsOut
            onStreamFinished: {
                const result = []
                for (const line of appsOut.text.trim().split("\n")) {
                    const parts = line.trim().split(/\s+/)
                    if (parts.length >= 2)
                        result.push({ name: parts[0], cpu: parts[1] })
                }
                root.activeApps = result
            }
        }
    }

    Process {
        id: notifyProc
        command: [
            "gdbus", "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", "org.freedesktop.Notifications.Notify",
            "Battery", "0", "", "Low battery",
            "Connect the laptop charger.", "[]", "{}", "10000"
        ]
    }

    Text {
        id: batteryText
        text: root.batteryIcon() + " " + root.percent + "%"
        color: root.percent <= 15 && !root.status.toLowerCase().includes("charging")
            ? Theme.red
            : (root.status.toLowerCase().includes("charging") ? Theme.green : Theme.fg)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.bold: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.opened = !root.opened
                if (root.opened)
                    root.appsProc.running = true
            }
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
            window: batteryText.QsWindow.window
            adjustment: PopupAdjustment.Slide
            gravity: Edges.Bottom | Edges.Right
            onAnchoring: {
                const pos = batteryText.QsWindow.contentItem.mapFromItem(
                    batteryText, batteryText.width / 2 - panel.width / 2, batteryText.height + 6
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
            height: content.implicitHeight + 32
            radius: 0
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.panelOpacity)
            border.width: 1
            border.color: Theme.border
            opacity: root.opened ? 1 : 0
            scale: root.opened ? 1 : 0.96

            Behavior on opacity {
                NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
            }

            Behavior on scale {
                NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
            }

            Column {
                id: content
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                spacing: 9

                RowLayout {
                    width: content.width
                    Text {
                        text: "Battery"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.bold: true
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.status
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                Text {
                    text: root.status.toLowerCase().includes("charging")
                        ? "Charging"
                        : "Estimated remaining: " + root.remaining
                    color: root.status.toLowerCase().includes("charging") ? Theme.green : Theme.yellow
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Rectangle {
                    width: content.width
                    height: 6
                    color: Theme.border
                    Rectangle {
                        width: parent.width * root.percent / 100
                        height: parent.height
                        color: root.percent <= 15 ? Theme.red : Theme.cyan
                    }
                }

                Text {
                    text: "High energy activity"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                Repeater {
                    model: root.activeApps
                    RowLayout {
                        required property var modelData
                        width: content.width
                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                        Text {
                            text: modelData.cpu + "% CPU"
                            color: Theme.cyan
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }
}

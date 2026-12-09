import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Column {
    id: root
    width: parent ? parent.width : 0
    spacing: 7
    property string mode: "dark"
    property bool applying: false

    function setMode(value) {
        if (root.mode === value || root.applying)
            return
        root.mode = value
        root.applying = true
        modeProc.command = [Theme.quickshellDir + "/set-theme-mode.sh", value]
        modeProc.running = true
    }

    Component.onCompleted: modeReader.running = true

    Process {
        id: modeReader
        command: ["cat", Theme.quickshellDir + "/theme-mode"]
        stdout: StdioCollector {
            id: modeOut
            onStreamFinished: {
                const value = modeOut.text.trim()
                if (value === "light" || value === "dark")
                    root.mode = value
            }
        }
    }

    Process {
        id: modeProc
        onExited: {
            root.applying = false
            PaletteLoader.reload()
        }
    }

    Text {
        text: "System theme"
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    RowLayout {
        width: root.width
        spacing: 8

        Repeater {
            model: [
                { value: "dark", label: "󰖔  Dark" },
                { value: "light", label: "󰖨  Light" }
            ]

            Rectangle {
                required property var modelData
                Layout.fillWidth: true
                height: 34
                color: root.mode === modelData.value ? Theme.primary : Theme.bg
                border.width: 1
                border.color: root.mode === modelData.value ? Theme.primary : Theme.border

                Behavior on color { ColorAnimation { duration: Theme.animationFast } }

                Text {
                    anchors.centerIn: parent
                    text: modelData.label
                    color: root.mode === modelData.value ? Theme.onAccent : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !root.applying
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.setMode(modelData.value)
                }
            }
        }
    }
}

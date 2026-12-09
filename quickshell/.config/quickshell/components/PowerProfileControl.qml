import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Column {
    id: root
    spacing: 6

    property string current: ""
    readonly property bool supported: current.length > 0
    readonly property var profiles: ["performance", "balanced", "power-saver"]

    function refresh() {
        getProc.running = false
        getProc.running = true
    }

    function setProfile(profile) {
        setProc.command = ["powerprofilesctl", "set", profile]
        setProc.running = true
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: getProc
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector {
            id: getOut
            onStreamFinished: {
                const value = getOut.text.trim()
                root.current = value.match(/^[a-z-]+$/) ? value : ""
            }
        }
    }

    Process {
        id: setProc
        onExited: refreshTimer.start()
    }

    Timer {
        id: refreshTimer
        interval: 300
        onTriggered: root.refresh()
    }

    RowLayout {
        width: root.width
        spacing: 10

        Text {
            text: "󰓅"
            color: root.supported ? Theme.yellow : Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 16
        }

        Column {
            Layout.fillWidth: true
            spacing: 1

            Text {
                text: "Power profile"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.bold: true
            }

            Text {
                text: root.supported ? root.current : "power-profiles-daemon unavailable"
                color: root.supported ? Theme.green : Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }
    }

    Row {
        visible: root.supported
        spacing: 6
        leftPadding: 26

        Repeater {
            model: root.profiles

            Rectangle {
                required property string modelData
                width: profileText.implicitWidth + 16
                height: 26
                radius: 0
                color: root.current === modelData ? Theme.cyan : Theme.surfaceHover
                border.width: 1
                border.color: root.current === modelData ? Theme.cyan : Theme.border

                Text {
                    id: profileText
                    anchors.centerIn: parent
                    text: modelData
                    color: root.current === modelData ? Theme.bg : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.setProfile(modelData)
                }
            }
        }
    }
}

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    implicitWidth: appLabel.implicitWidth
    implicitHeight: appLabel.implicitHeight
    readonly property bool opened: Theme.activePanel === "apps"
    property var apps: []

    function refresh() {
        listProc.running = false
        listProc.running = true
    }

    function killProcess(pid) {
        killProc.command = ["kill", pid.toString()]
        killProc.startDetached()
        refreshTimer.start()
    }

    function parse(text) {
        const result = []
        for (const line of text.trim().split("\n")) {
            const parts = line.trim().split(/\s+/)
            if (parts.length < 4 || !/^\d+$/.test(parts[0]))
                continue
            result.push({
                pid: parseInt(parts[0]),
                name: parts[1],
                cpu: parts[2],
                memory: parts[3]
            })
        }
        root.apps = result
    }

    Component.onCompleted: refresh()

    Timer {
        id: refreshTimer
        interval: 700
        onTriggered: root.refresh()
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: listProc
        command: [
            "sh", "-c",
            "ps -u \"$USER\" -o pid=,comm=,%cpu=,%mem= --sort=-%cpu | awk '$2 !~ /^(quickshell|mango|qs)$/ {print}' | head -30"
        ]
        stdout: StdioCollector {
            id: listOut
            onStreamFinished: root.parse(listOut.text)
        }
    }

    Process { id: killProc }

    Text {
        id: appLabel
        text: "󰏘 " + root.apps.length
        color: root.opened ? Theme.primary : Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.bold: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                Theme.togglePanel("apps")
                if (root.opened)
                    root.refresh()
            }
        }
    }

    BarPopup {
        id: popup
        opened: root.opened
        anchorItem: root
        anchorOffsetX: root.width - panelWidth / 2
        panelWidth: 390
        panelHeight: Math.min(list.implicitHeight + 54, 520)
        onCloseRequested: Theme.closePanels()

        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 8

                RowLayout {
                    width: parent.width
                    Text {
                        text: "Background applications"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    Text {
                        text: root.apps.length + " running"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                Text {
                    text: "User processes · click Kill to stop one"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }

                Flickable {
                    width: parent.width
                    height: parent.height - y
                    contentWidth: width
                    contentHeight: list.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: list
                        width: parent.width
                        spacing: 2

                        Repeater {
                            model: root.apps

                            Rectangle {
                                required property var modelData
                                width: list.width
                                height: 34
                                color: rowHover.hovered ? Theme.surfaceHover : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    spacing: 7

                                    Text {
                                        text: modelData.name
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: modelData.cpu + "% / " + modelData.memory + "%"
                                        color: Theme.muted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 9
                                    }
                                    Text {
                                        text: "Kill"
                                        color: Theme.red
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.killProcess(modelData.pid)
                                        }
                                    }
                                }
                                HoverHandler { id: rowHover }
                            }
                        }
                    }
                }
            }
        }
    }

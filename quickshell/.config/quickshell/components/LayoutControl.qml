import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Column {
    id: root
    width: parent ? parent.width : 0
    spacing: 7
    property var layouts: []
    property string currentSymbol: ""
    property string currentName: "Loading…"

    function updateCurrentName() {
        for (const layout of root.layouts) {
            if (layout.symbol === root.currentSymbol) {
                root.currentName = layout.name
                return
            }
        }
    }

    function refresh() {
        layoutsProc.running = false
        layoutsProc.running = true
        tagsProc.running = false
        tagsProc.running = true
    }

    function selectLayout(name) {
        setProc.command = ["mmsg", "dispatch", "setlayout," + name]
        setProc.running = true
        root.currentName = name
        root.refresh()
    }

    Component.onCompleted: refresh()

    Process {
        id: layoutsProc
        command: ["mmsg", "get", "layouts"]
        stdout: StdioCollector {
            id: layoutsOut
            onStreamFinished: {
                try {
                    const result = JSON.parse(layoutsOut.text)
                    root.layouts = result.layouts || []
                    root.updateCurrentName()
                } catch (error) {
                    root.layouts = []
                }
            }
        }
    }

    Process {
        id: tagsProc
        command: ["mmsg", "get", "all-tags"]
        stdout: StdioCollector {
            id: tagsOut
            onStreamFinished: {
                try {
                    const result = JSON.parse(tagsOut.text)
                    const monitors = result.all_tags || []
                    for (const monitor of monitors) {
                        for (const tag of monitor.tags || []) {
                            if (tag.is_active) {
                                root.currentSymbol = tag.layout || ""
                                root.updateCurrentName()
                                return
                            }
                        }
                    }
                } catch (error) {
                    root.currentName = "Unknown"
                }
            }
        }
    }

    Process { id: setProc }

    RowLayout {
        width: root.width
        Text {
            text: "󰕰"
            color: Theme.primary
            font.family: Theme.fontFamily
            font.pixelSize: 16
        }
        Column {
            Layout.fillWidth: true
            spacing: 1
            Text {
                text: "Mango layout"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.bold: true
            }
            Text {
                text: root.currentName + " — " + root.layouts.length + " available"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }
    }

    GridLayout {
        width: root.width
        columns: 2
        columnSpacing: 8
        rowSpacing: 6

        Repeater {
            model: root.layouts

            Rectangle {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 32
                color: root.currentSymbol === modelData.symbol ? Theme.primary : Theme.bg
                border.width: 1
                border.color: root.currentSymbol === modelData.symbol ? Theme.primary : Theme.border

                Behavior on color {
                    ColorAnimation {
                        duration: Theme.animationFast
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 7

                    Text {
                        text: modelData.symbol
                        color: root.currentSymbol === modelData.symbol ? Theme.onAccent : Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.bold: true
                        Layout.preferredWidth: 25
                    }

                    Text {
                        text: modelData.name.replace("_", " ")
                        color: root.currentSymbol === modelData.symbol ? Theme.onAccent : Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectLayout(modelData.name)
                }
            }
        }
    }
}

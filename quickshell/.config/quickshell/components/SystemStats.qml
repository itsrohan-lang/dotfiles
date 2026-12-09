import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    spacing: Theme.spacing

    property int cpuUsage: 0
    property int memUsage: 0
    property int memUsedKb: 0
    property int memTotalKb: 0
    property int swapUsage: 0
    property var coreUsages: []
    property var appUsage: []
    property int lastCpuIdle: 0
    property int lastCpuTotal: 0
    property var lastCores: ({})
    readonly property string panelMode: Theme.activePanel === "ram" ? "ram" : "cpu"
    readonly property bool panelOpen: Theme.activePanel === "cpu" || Theme.activePanel === "ram"
    property Item popupAnchor: cpuText

    function refresh() {
        cpuProc.running = true
        memProc.running = true
        appsProc.running = true
    }

    function parseCpu(text) {
        const next = {}
        const usages = []

        for (const line of text.trim().split("\n")) {
            const parts = line.trim().split(/\s+/)
            if (parts.length < 8 || !/^cpu[0-9]+$/.test(parts[0]))
                continue

            const idle = (parseInt(parts[4]) || 0) + (parseInt(parts[5]) || 0)
            const total = parts.slice(1, 8).reduce((sum, value) => sum + (parseInt(value) || 0), 0)
            const previous = root.lastCores[parts[0]]
            let usage = 0
            if (previous && total > previous.total) {
                usage = Math.round(100 * (1 - (idle - previous.idle) / (total - previous.total)))
                usage = Math.max(0, Math.min(100, usage))
            }

            next[parts[0]] = { idle: idle, total: total }
            usages.push(usage)
        }

        root.lastCores = next
        root.coreUsages = usages
        if (usages.length > 0)
            root.cpuUsage = Math.round(usages.reduce((a, b) => a + b, 0) / usages.length)
    }

    function parseMemory(text) {
        const parts = text.trim().split(/\s+/).map(Number)
        const total = parts[0] || 1
        const available = parts[1] || 0
        const swapTotal = parts[2] || 0
        const swapFree = parts[3] || 0
        root.memTotalKb = total
        root.memUsedKb = Math.max(0, total - available)
        root.memUsage = Math.round(100 * (total - available) / total)
        root.swapUsage = swapTotal > 0 ? Math.round(100 * (swapTotal - swapFree) / swapTotal) : 0
    }

    function formatMemory(kilobytes) {
        const megabytes = kilobytes / 1024
        return megabytes >= 1024
            ? (megabytes / 1024).toFixed(2) + " GB"
            : Math.round(megabytes) + " MB"
    }

    function parseApps(text) {
        const result = []
        for (const line of text.trim().split("\n")) {
            const parts = line.trim().split(/\s+/)
            if (parts.length < 2 || parts[0] === "SWAP")
                continue
            result.push({ name: parts.slice(0, -1).join(" "), rss: parseInt(parts[parts.length - 1]) || 0 })
        }
        root.appUsage = result
    }

    function toggle(mode) {
        Theme.togglePanel(mode)
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: cpuProc
        command: ["sh", "-c", "awk '/^cpu[0-9]+ / {print}' /proc/stat"]
        stdout: StdioCollector {
            id: cpuOut
            onStreamFinished: root.parseCpu(cpuOut.text)
        }
    }

    Process {
        id: memProc
        command: ["sh", "-c", "awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} /^SwapTotal:/{st=$2} /^SwapFree:/{sf=$2} END{print t, a, st, sf}' /proc/meminfo"]
        stdout: StdioCollector {
            id: memOut
            onStreamFinished: root.parseMemory(memOut.text)
        }
    }

    Process {
        id: appsProc
        command: ["sh", "-c", "ps -eo comm=,rss= --sort=-rss | head -n 8"]
        stdout: StdioCollector {
            id: appsOut
            onStreamFinished: root.parseApps(appsOut.text)
        }
    }

    Text {
        id: cpuText
        Layout.alignment: Qt.AlignVCenter
        text: "󰍛 " + root.cpuUsage + "%"
        color: root.cpuUsage >= 80 ? Theme.red : Theme.yellow
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.bold: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.popupAnchor = cpuText
                root.toggle("cpu")
            }
        }
    }

    Rectangle {
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: 1
        Layout.preferredHeight: 14
        color: Theme.muted
    }

    Text {
        id: ramText
        Layout.alignment: Qt.AlignVCenter
        text: "󰘚 " + root.memUsage + "%"
        color: Theme.cyan
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.bold: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.popupAnchor = ramText
                root.toggle("ram")
            }
        }
    }

    BarPopup {
        id: popup
        opened: root.panelOpen
        anchorItem: root.popupAnchor || root
        anchorOffsetX: (root.popupAnchor ? root.popupAnchor.width : root.width) / 2 - panelWidth / 2
        panelWidth: 360
        panelHeight: Math.min(content.implicitHeight + 32, 500)
        animate: false
        onCloseRequested: Theme.closePanels()

        Flickable {
            anchors.fill: parent
            anchors.margins: 16
            contentWidth: width
            contentHeight: content.implicitHeight
            clip: true

            Column {
                id: content
                width: parent.width
                spacing: 10

                RowLayout {
                    width: content.width
                    Text {
                        text: root.panelMode === "cpu" ? "CPU cores" : "Memory usage"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.bold: true
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "×"
                        color: Theme.muted
                        font.pixelSize: 20
                        MouseArea {
                            anchors.fill: parent
                            onClicked: Theme.closePanels()
                        }
                    }
                }

                    Grid {
                        visible: root.panelMode === "cpu"
                        width: content.width
                        columns: 4
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: root.coreUsages
                            Rectangle {
                                required property int modelData
                                required property int index
                                width: (content.width - 24) / 4
                                height: 52
                                radius: 0
                                color: Theme.surfaceHover
                                border.width: 1
                                border.color: modelData >= 80 ? Theme.red : Theme.border

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 2
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "C" + (index + 1)
                                        color: Theme.muted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData + "%"
                                        color: modelData >= 80 ? Theme.red : Theme.cyan
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 14
                                        font.bold: true
                                    }
                                }
                            }
                        }
                    }

                    Column {
                        visible: root.panelMode === "ram"
                        width: content.width
                        spacing: 7

                        Text {
                            text: "RAM used: " + root.formatMemory(root.memUsedKb)
                                + " / " + root.formatMemory(root.memTotalKb) + " total"
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.bold: true
                        }

                        Rectangle {
                            width: parent.width
                            height: 6
                            color: Theme.border
                            Rectangle {
                                width: parent.width * root.memUsage / 100
                                height: parent.height
                                color: Theme.cyan
                            }
                        }

                        Text {
                            text: root.memUsage + "% used"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }

                        Text {
                            text: "Swap usage: " + root.swapUsage + "%"
                            color: Theme.yellow
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }

                        Rectangle {
                            width: parent.width
                            height: 6
                            color: Theme.border
                            Rectangle {
                                width: parent.width * root.swapUsage / 100
                                height: parent.height
                                color: Theme.yellow
                            }
                        }

                        Text {
                            text: "Top applications by RAM"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        Repeater {
                            model: root.appUsage
                            RowLayout {
                                required property var modelData
                                width: parent.width
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: modelData.rss >= 1024
                                        ? (modelData.rss / 1024).toFixed(1) + " MB"
                                        : modelData.rss + " KB"
                                    color: Theme.cyan
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }
                }
            }
        }
    }

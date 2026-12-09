import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    implicitWidth: wifiLabel.implicitWidth
    implicitHeight: wifiLabel.implicitHeight

    property var wifi: null
    property var ethernet: null
    property var services: []
    property var connectedWifi: null
    property var connectedEthernet: null
    property string networkInterface: ""
    property real downloadMbps: 0
    property real uploadMbps: 0
    readonly property bool opened: Theme.activePanel === "wifi"
    property string password: ""
    property var pendingService: null

    onOpenedChanged: {
        if (!opened)
            root.pendingService = null
    }

    function refresh() {
        techProc.running = true
        servicesProc.running = true
    }

    function parseTech(text) {
        const lines = text.split("\n")
        let current = null
        function store(tech) {
            if (!tech)
                return
            if (tech.type === "wifi")
                root.wifi = tech
            else if (tech.type === "ethernet")
                root.ethernet = tech
        }

        for (const raw of lines) {
            const line = raw.trim()
            if (line.startsWith("/net/connman/technology/")) {
                store(current)
                current = { type: line.split("/").pop(), powered: false, connected: false }
            } else if (current && line.includes("=")) {
                const pivot = line.indexOf("=")
                const key = line.slice(0, pivot).trim()
                const value = line.slice(pivot + 1).trim()
                if (key === "Type")
                    current.type = value
                else if (key === "Powered")
                    current.powered = value === "True"
                else if (key === "Connected")
                    current.connected = value === "True"
            }
        }
        store(current)
    }

    function parseServices(text) {
        const result = []
        for (const raw of text.split("\n")) {
            const line = raw.trim()
            const match = line.match(/^(\*?)([A-Z]*)\s+(.+?)\s+(\S+)$/)
            if (!match)
                continue
            const flags = match[2]
            result.push({
                favorite: match[1] === "*",
                connected: flags.includes("C") || flags.includes("O"),
                name: match[3].trim(),
                id: match[4]
            })
        }
        root.services = result.filter(s => s.id.startsWith("wifi_"))
        root.connectedWifi = result.find(s => s.id.startsWith("wifi_") && s.connected) ?? null
        root.connectedEthernet = result.find(s => s.id.startsWith("ethernet_") && s.connected) ?? null
    }

    function parseNetworkRate(line) {
        try {
            const result = JSON.parse(line)
            root.networkInterface = result.interface || ""
            root.downloadMbps = Math.max(0, Number(result.downloadMbps) || 0)
            root.uploadMbps = Math.max(0, Number(result.uploadMbps) || 0)
        } catch (error) {
            console.warn("Network monitor: could not parse interface rates")
        }
    }

    function formatSpeed(value) {
        if (value >= 1000)
            return (value / 1000).toFixed(2) + " Gbps"
        return value.toFixed(1) + " Mbps"
    }

    function startSpeedTest() {
        Theme.closePanels()
        speedTest.opened = true
        speedTest.startTest()
    }

    function toggleWifi() {
        actionProc.command = ["connmanctl", root.wifi && root.wifi.powered ? "disable" : "enable", "wifi"]
        actionProc.running = true
    }

    function selectService(service) {
        if (service.connected) {
            actionProc.command = ["connmanctl", "disconnect", service.id]
            actionProc.running = true
            return
        }
        root.pendingService = service
        root.password = ""
        passwordFocusTimer.restart()
    }

    Timer {
        id: passwordFocusTimer
        interval: 80
        onTriggered: {
            if (root.opened && root.pendingService !== null)
                passwordInput.forceActiveFocus()
        }
    }

    function connectPending() {
        if (!root.pendingService)
            return
        connectProc.command = [
            "sh", "-c",
            "printf '%s\\n' 'agent on' \"connect $1\" \"$2\" quit | connmanctl",
            "sh", root.pendingService.id, root.password
        ]
        connectProc.running = true
        root.pendingService = null
        root.password = ""
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: techProc
        command: ["connmanctl", "technologies"]
        stdout: StdioCollector {
            id: techOut
            onStreamFinished: root.parseTech(techOut.text)
        }
    }

    Process {
        id: servicesProc
        command: ["connmanctl", "services"]
        stdout: StdioCollector {
            id: servicesOut
            onStreamFinished: root.parseServices(servicesOut.text)
        }
    }

    Process {
        id: actionProc
        onExited: refreshTimer.start()
    }

    Process {
        id: connectProc
        onExited: refreshTimer.start()
    }

    Process {
        id: networkRateProc
        running: true
        command: ["python3", Theme.quickshellDir + "/network-speed-monitor.py"]
        stdout: SplitParser {
            onRead: line => root.parseNetworkRate(line)
        }
        onExited: networkRateRestart.start()
    }

    Timer {
        id: networkRateRestart
        interval: 2000
        onTriggered: networkRateProc.running = true
    }

    Timer {
        id: refreshTimer
        interval: 500
        onTriggered: root.refresh()
    }

    Text {
        id: wifiLabel
        text: root.wifi
            ? (root.wifi.connected ? "󰤨" : "󰤭")
            : "\uf0e8"
        color: root.wifi
            ? (root.wifi.connected ? Theme.cyan : Theme.muted)
            : (root.ethernet && root.ethernet.connected ? Theme.cyan : Theme.muted)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.bold: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                Theme.togglePanel("wifi")
                if (root.opened)
                    root.refresh()
            }
        }
    }

    BarPopup {
        id: popup
        opened: root.opened
        anchorItem: wifiLabel
        anchorOffsetX: wifiLabel.width / 2 - panelWidth / 2
        panelWidth: 350
        panelHeight: Math.min(content.implicitHeight + 32, 580)
        onCloseRequested: {
            root.pendingService = null
            Theme.closePanels()
        }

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
                            text: root.wifi ? "Wi-Fi" : "Ethernet"
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            font.bold: true
                        }
                        Item { Layout.fillWidth: true }
                        ToggleSwitch {
                            visible: root.wifi !== null
                            checked: root.wifi ? root.wifi.powered : false
                            enabled: root.wifi !== null
                            onToggled: root.toggleWifi()
                        }
                    }

                    Rectangle {
                        visible: root.networkInterface.length > 0
                        width: content.width
                        implicitHeight: speedSummary.implicitHeight + 16
                        color: Theme.bg
                        border.width: 1
                        border.color: Theme.border

                        Column {
                            id: speedSummary
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 6

                            RowLayout {
                                width: parent.width
                                Text {
                                    Layout.fillWidth: true
                                    text: root.connectedWifi
                                        ? root.connectedWifi.name
                                        : (root.connectedEthernet ? "Ethernet" : "Internet connection")
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: root.networkInterface
                                    color: Theme.muted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }
                            }

                            RowLayout {
                                width: parent.width
                                Text {
                                    Layout.fillWidth: true
                                    text: "↓ " + root.formatSpeed(root.downloadMbps)
                                    color: Theme.cyan
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                }
                                Text {
                                    text: "↑ " + root.formatSpeed(root.uploadMbps)
                                    color: Theme.green
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: content.width
                        height: 34
                        color: speedTestHover.hovered ? Theme.surfaceHover : Theme.bg
                        border.width: 1
                        border.color: Theme.cyan
                        opacity: root.networkInterface.length > 0 ? 1 : 0.5

                        Text {
                            anchors.centerIn: parent
                            text: "Run Cloudflare speed test"
                            color: Theme.cyan
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.bold: true
                        }

                        HoverHandler { id: speedTestHover }

                        MouseArea {
                            anchors.fill: parent
                            enabled: root.networkInterface.length > 0
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: root.startSpeedTest()
                        }
                    }

                    Text {
                        visible: !root.wifi && !root.ethernet
                        text: "No wired or Wi-Fi technology detected"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    Text {
                        visible: !root.wifi && root.ethernet && !root.ethernet.connected
                        text: "Ethernet is disconnected"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    Text {
                        visible: root.wifi && !root.wifi.powered
                        text: "Wi-Fi is off"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    Text {
                        visible: root.wifi && root.wifi.powered
                        text: "Available networks"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    Repeater {
                        model: root.wifi && root.wifi.powered ? root.services : []

                        Rectangle {
                            required property var modelData
                            width: content.width
                            height: 38
                            radius: 0
                            color: modelData.connected ? Theme.surfaceHover : "transparent"
                            border.width: modelData.connected ? 1 : 0
                            border.color: Theme.cyan

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                Text {
                                    text: modelData.connected ? "󰤨" : "󰤯"
                                    color: modelData.connected ? Theme.cyan : Theme.muted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 15
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.name
                                    color: Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: modelData.connected ? "Connected" : "Connect"
                                    color: modelData.connected ? Theme.green : Theme.cyan
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selectService(modelData)
                            }
                        }
                    }

                    Column {
                        visible: root.pendingService !== null
                        width: content.width
                        spacing: 6

                        Text {
                            text: "Password for " + (root.pendingService ? root.pendingService.name : "")
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        RowLayout {
                            width: parent.width
                            TextInput {
                                id: passwordInput
                                Layout.fillWidth: true
                                height: 30
                                color: Theme.fg
                                echoMode: TextInput.Password
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                leftPadding: 8
                                verticalAlignment: TextInput.AlignVCenter
                                text: root.password
                                onTextChanged: root.password = text
                                clip: true
                                focus: root.pendingService !== null
                                Keys.onReturnPressed: root.connectPending()
                                Keys.onEscapePressed: {
                                    root.pendingService = null
                                    Theme.closePanels()
                                }
                            }
                            Rectangle {
                                width: 70
                                height: 30
                                color: Theme.cyan
                                Text {
                                    anchors.centerIn: parent
                                    text: "Connect"
                                    color: Theme.bg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.connectPending()
                                }
                            }
                        }

                    }
                }
            }
        }

    SpeedTest {
        id: speedTest
    }
}

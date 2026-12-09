import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Column {
    id: root
    spacing: 6

    property var technologies: []
    property var services: []

    readonly property var ethernet: technologies.find(t => t.type === "ethernet") ?? null
    readonly property var wifi: technologies.find(t => t.type === "wifi") ?? null
    readonly property var wifiServices: services.filter(s => s.id.startsWith("wifi_"))
    readonly property bool anyConnected: technologies.some(t => t.connected)

    function refresh() {
        techProc.running = true
        svcProc.running = true
    }

    function run(args) {
        actionProc.command = args
        actionProc.running = true
    }

    function setTechPower(type, on) {
        root.run(["connmanctl", on ? "enable" : "disable", type])
    }

    function toggleService(service) {
        root.run(["connmanctl", service.connected ? "disconnect" : "connect", service.id])
    }

    function parseTechnologies(text) {
        const result = []
        let current = null

        for (const raw of text.split("\n")) {
            const line = raw.trim()

            if (line.startsWith("/net/connman/technology/")) {
                if (current)
                    result.push(current)
                current = {
                    type: line.split("/").pop(),
                    name: "",
                    powered: false,
                    connected: false
                }
            } else if (current && line.includes("=")) {
                const pivot = line.indexOf("=")
                const key = line.slice(0, pivot).trim()
                const value = line.slice(pivot + 1).trim()

                if (key === "Name")
                    current.name = value
                else if (key === "Powered")
                    current.powered = value === "True"
                else if (key === "Connected")
                    current.connected = value === "True"
                else if (key === "Type")
                    current.type = value
            }
        }

        if (current)
            result.push(current)
        root.technologies = result
    }

    function parseServices(text) {
        const result = []

        for (const raw of text.split("\n")) {
            const line = raw.trim()
            if (!line)
                continue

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

        root.services = result
    }

    function statusText(tech) {
        if (!tech)
            return "Not available"
        if (tech.connected)
            return "Connected"
        return tech.powered ? "Disconnected" : "Off"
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
            onStreamFinished: root.parseTechnologies(techOut.text)
        }
    }

    Process {
        id: svcProc
        command: ["connmanctl", "services"]
        stdout: StdioCollector {
            id: svcOut
            onStreamFinished: root.parseServices(svcOut.text)
        }
    }

    Process {
        id: actionProc
        onExited: refreshTimer.start()
    }

    Timer {
        id: refreshTimer
        interval: 300
        onTriggered: root.refresh()
    }

    RowLayout {
        width: root.width

        Text {
            text: "Network"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: true
        }

        Item { Layout.fillWidth: true }

        Rectangle {
            width: 8
            height: 8
            radius: 0
            color: root.anyConnected ? Theme.green : Theme.muted
        }
    }

    RowLayout {
        width: root.width
        spacing: 10

        Text {
            text: "\uf0e8"
            color: root.ethernet ? Theme.cyan : Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 15
        }

        Column {
            spacing: 1
            Layout.fillWidth: true

            Text {
                text: "Ethernet"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }

            Text {
                text: root.statusText(root.ethernet)
                color: root.ethernet && root.ethernet.connected ? Theme.green : Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }

        ToggleSwitch {
            checked: root.ethernet ? root.ethernet.powered : false
            enabled: root.ethernet !== null
            onToggled: root.setTechPower("ethernet", !root.ethernet.powered)
        }
    }

    RowLayout {
        width: root.width
        spacing: 10

        Text {
            text: "\uf1eb"
            color: root.wifi ? Theme.cyan : Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 15
        }

        Column {
            spacing: 1
            Layout.fillWidth: true

            Text {
                text: "Wi-Fi"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }

            Text {
                text: root.statusText(root.wifi)
                color: root.wifi && root.wifi.connected ? Theme.green : Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }

        ToggleSwitch {
            checked: root.wifi ? root.wifi.powered : false
            enabled: root.wifi !== null
            onToggled: root.setTechPower("wifi", !root.wifi.powered)
        }
    }

    Repeater {
        model: root.wifiServices

        Rectangle {
            required property var modelData

            width: root.width
            height: 34
            radius: 0
            color: serviceHover.hovered ? Theme.surfaceHover : "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 8

                Text {
                    text: "\uf1eb"
                    color: modelData.connected ? Theme.cyan : Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }

                Text {
                    Layout.fillWidth: true
                    text: modelData.name
                    elide: Text.ElideRight
                    color: modelData.connected ? Theme.green : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Text {
                    text: modelData.connected ? "Connected" : (modelData.favorite ? "Saved" : "Open")
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
            }

            HoverHandler { id: serviceHover }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleService(modelData)
            }
        }
    }
}

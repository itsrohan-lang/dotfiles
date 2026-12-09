import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    width: parent ? parent.width : 0
    implicitHeight: 38
    property bool opened: false
    property var accounts: []
    property var events: []
    property string message: ""
    signal keyboardRequested()

    onOpenedChanged: {
        if (opened) {
            load()
            focusTimer.restart()
        }
    }

    Timer {
        id: focusTimer
        interval: 150
        onTriggered: {
            if (root.opened)
                name.forceActiveFocus()
        }
    }

    function load() {
        listProc.running = false
        listProc.running = true
    }

    function sync() {
        syncProc.running = false
        syncProc.running = true
    }

    function loadEvents() {
        eventsProc.running = false
        eventsProc.running = true
    }

    function addAccount() {
        addProc.command = [
            "python3", Theme.calendarSyncScript, "add",
            name.text, url.text, username.text, password.text
        ]
        addProc.running = true
    }

    Component.onCompleted: {
        load()
        loadEvents()
    }

    Timer {
        interval: 900000
        running: root.accounts.length > 0
        repeat: true
        onTriggered: root.sync()
    }

    Process {
        id: listProc
        command: ["python3", Theme.calendarSyncScript, "list"]
        stdout: StdioCollector {
            id: output
            onStreamFinished: {
                try {
                    const value = JSON.parse(output.text)
                    if (Array.isArray(value))
                        root.accounts = value
                } catch (error) {
                    root.message = output.text.trim()
                }
            }
        }
    }

    Process {
        id: addProc
        onExited: function(code) {
            if (code === 0)
                root.sync()
            else
                root.message = "Could not save account"
        }
    }

    Process {
        id: syncProc
        command: ["python3", Theme.calendarSyncScript, "sync"]
        stdout: StdioCollector {
            id: syncOutput
            onStreamFinished: {
                try {
                    const value = JSON.parse(syncOutput.text)
                    root.message = value.errors && value.errors.length
                        ? value.errors.join(" | ")
                        : "Synced " + value.events + " events"
                } catch (error) {
                    root.message = "Sync failed"
                }
                root.load()
                root.loadEvents()
            }
        }
    }

    Process {
        id: eventsProc
        command: ["python3", Theme.calendarSyncScript, "events"]
        stdout: StdioCollector {
            id: eventsOutput
            onStreamFinished: {
                try {
                    root.events = JSON.parse(eventsOutput.text)
                } catch (error) {
                    root.events = []
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: hover.hovered ? Theme.surfaceHover : "transparent"
        RowLayout {
            anchors.fill: parent
            spacing: 10
            Text { text: "󰃭"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: 16 }
            Column {
                Layout.fillWidth: true
                spacing: 1
                Text { text: "Calendar accounts"; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: 13; font.bold: true }
                Text { text: root.accounts.length + " connected — click to manage"; color: Theme.muted; font.family: Theme.fontFamily; font.pixelSize: 11 }
            }
            Text { text: "Open 󰅂"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: 10 }
        }
        HoverHandler { id: hover }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.keyboardRequested()
                root.opened = true
                root.load()
            }
        }
    }

    PanelWindow {
        id: popup
        anchors.top: true
        anchors.left: true
        anchors.right: true
        anchors.bottom: true
        exclusiveZone: 0
        visible: root.opened
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.opened
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None

        Shortcut { sequence: "Escape"; enabled: root.opened; onActivated: root.opened = false }

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: 410
            height: form.implicitHeight + 32
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.panelOpacity)
            border.width: 1
            border.color: Theme.border
            opacity: root.opened ? 1 : 0
            scale: root.opened ? 1 : 0.96
            Behavior on opacity { NumberAnimation { duration: Theme.animationNormal } }
            Behavior on scale { NumberAnimation { duration: Theme.animationNormal } }

            Column {
                id: form
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                RowLayout {
                    width: parent.width
                    Text { text: "Calendar accounts"; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: 16; font.bold: true; Layout.fillWidth: true }
                    Text {
                        text: "×"; color: Theme.muted; font.pixelSize: 20
                        MouseArea { anchors.fill: parent; onClicked: root.opened = false }
                    }
                }

                Text {
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: "CalDAV works with Google, Nextcloud, iCloud, Fastmail, and most calendar providers. Use an app password when required."
                    color: Theme.muted; font.family: Theme.fontFamily; font.pixelSize: 10
                }

                Repeater {
                    model: root.accounts
                    RowLayout {
                        required property var modelData
                        width: form.width
                        Text { text: "󰃭  " + modelData.name; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: 11; Layout.fillWidth: true; elide: Text.ElideMiddle }
                        Text {
                            text: "×"; color: Theme.red; font.pixelSize: 16
                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    removeProc.command = [
                                        "python3", Theme.calendarSyncScript,
                                        "remove", modelData.name
                                    ]
                                    removeProc.running = true
                                }
                            }
                        }
                    }
                }

                Text {
                    visible: root.events.length > 0
                    text: "Upcoming events"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                Repeater {
                    model: root.events.slice(0, 8)
                    RowLayout {
                        required property var modelData
                        width: form.width
                        Text {
                            text: modelData.date
                            color: Theme.secondary
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            Layout.preferredWidth: 82
                        }
                        Text {
                            text: modelData.summary
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }
                }

                Rectangle { width: form.width; height: 1; color: Theme.border }
                Text { text: "Add or replace account"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: 11 }

                TextField { id: name; placeholderText: "Account name"; width: form.width; focus: root.opened; selectByMouse: true }
                TextField { id: url; placeholderText: "CalDAV calendar URL"; width: form.width }
                TextField { id: username; placeholderText: "Username / email"; width: form.width }
                TextField { id: password; placeholderText: "Password or app password"; echoMode: TextInput.Password; width: form.width }

                RowLayout {
                    width: form.width
                    Text { text: root.message; color: Theme.muted; font.family: Theme.fontFamily; font.pixelSize: 10; Layout.fillWidth: true; elide: Text.ElideRight }
                    Button {
                        text: "Add & sync"
                        onClicked: {
                            root.addAccount()
                            password.text = ""
                        }
                    }
                }
            }
        }
    }

    Process {
        id: removeProc
        onExited: root.load()
    }
}

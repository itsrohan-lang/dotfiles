import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    width: parent ? parent.width : 0
    implicitHeight: 32
    property bool opened: false
    property var accounts: []
    property string message: ""
    signal keyboardRequested()
    signal eventAdded()
    readonly property var calendarOptions: [{ name: "Local calendar", local: true }].concat(root.accounts)

    onOpenedChanged: {
        if (opened) {
            loadAccounts()
            focusTimer.restart()
        }
    }

    Timer {
        id: focusTimer
        interval: 150
        onTriggered: {
            if (root.opened)
                summary.forceActiveFocus()
        }
    }

    function loadAccounts() {
        accountsProc.running = false
        accountsProc.running = true
    }

    function addEvent() {
        if (account.currentIndex < 0 || !summary.text || !date.text)
            return
        if (account.currentIndex === 0) {
            eventProc.command = [
                "python3", Theme.calendarSyncScript, "add-local-event",
                summary.text, date.text, start.text, end.text
            ]
        } else {
            eventProc.command = [
                "python3", Theme.calendarSyncScript, "add-event",
                root.accounts[account.currentIndex - 1].name,
                summary.text, date.text, start.text, end.text
            ]
        }
        eventProc.running = true
    }

    Component.onCompleted: loadAccounts()

    Process {
        id: accountsProc
        command: ["python3", Theme.calendarSyncScript, "list"]
        stdout: StdioCollector {
            id: accountsOut
            onStreamFinished: {
                try {
                    root.accounts = JSON.parse(accountsOut.text)
                } catch (error) {
                    root.accounts = []
                }
            }
        }
    }

    Process {
        id: eventProc
        stdout: StdioCollector {
            id: eventOut
            onStreamFinished: {
                root.message = eventOut.text.trim()
                syncProc.running = true
            }
        }
        onExited: function(code) {
            if (code === 0) {
                root.eventAdded()
                root.opened = false
            }
        }
    }

    Process {
        id: syncProc
        command: ["python3", Theme.calendarSyncScript, "sync"]
    }

    Rectangle {
        anchors.fill: parent
        color: hover.hovered ? Theme.surfaceHover : "transparent"
        RowLayout {
            anchors.fill: parent
            spacing: 8
            Text { text: "󰃭"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: 15 }
            Text {
                text: "Add event"
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 11
                Layout.fillWidth: true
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
                root.loadAccounts()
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
            width: 360
            height: form.implicitHeight + 32
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.panelOpacity)
            border.width: 1
            border.color: Theme.border

            Column {
                id: form
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                RowLayout {
                    width: parent.width
                    Text { text: "Add calendar event"; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: 15; font.bold: true; Layout.fillWidth: true }
                    Text { text: "×"; color: Theme.muted; font.pixelSize: 20; MouseArea { anchors.fill: parent; onClicked: root.opened = false } }
                }

                ComboBox {
                    id: account
                    width: parent.width
                    model: root.calendarOptions
                    textRole: "name"
                    enabled: true
                }
                TextField {
                    id: summary
                    width: parent.width
                    placeholderText: "Event title"
                    focus: root.opened
                    selectByMouse: true
                }
                RowLayout {
                    width: parent.width
                    TextField { id: date; text: Qt.formatDate(new Date(), "yyyy-MM-dd"); placeholderText: "YYYY-MM-DD"; selectByMouse: true; Layout.fillWidth: true }
                    TextField { id: start; text: "09:00"; placeholderText: "Start"; selectByMouse: true; Layout.preferredWidth: 75 }
                    TextField { id: end; text: "10:00"; placeholderText: "End"; selectByMouse: true; Layout.preferredWidth: 75 }
                }
                Text { text: root.message; color: Theme.muted; font.family: Theme.fontFamily; font.pixelSize: 10; elide: Text.ElideRight }
                Button {
                    text: "Add event"
                    enabled: summary.text.length > 0
                    onClicked: root.addEvent()
                }
            }
        }
    }
}

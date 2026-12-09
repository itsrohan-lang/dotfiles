import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight
    readonly property bool opened: Theme.activePanel === "clipboard"
    property string query: ""
    property var entries: []

    onOpenedChanged: {
        if (opened) {
            if (!watchProc.running)
                watchProc.running = true
            root.query = ""
            root.refresh()
            focusTimer.restart()
        }
    }

    readonly property var filteredEntries: {
        const needle = root.query.toLowerCase()
        return root.entries.filter(function(entry) {
            return !needle || entry.toLowerCase().indexOf(needle) !== -1
        })
    }

    function refresh() {
        listProc.running = false
        listProc.running = true
    }

    function copyEntry(entry) {
        copyProc.command = [
            "sh", "-c",
            "printf '%s' \"$1\" | cliphist decode | wl-copy >/dev/null 2>&1",
            "sh", entry
        ]
        copyProc.startDetached()
        Theme.closePanels()
    }

    function deleteEntry(entry) {
        const tab = entry.indexOf("\t")
        const query = tab >= 0 ? entry.slice(tab + 1) : entry.replace(/^[^ ]+ /, "")
        deleteProc.command = ["cliphist", "delete-query", query]
        deleteProc.startDetached()
        refreshTimer.start()
    }

    function deleteAll() {
        wipeProc.command = ["cliphist", "wipe"]
        wipeProc.startDetached()
        root.entries = []
    }

    Timer {
        id: refreshTimer
        interval: 400
        onTriggered: root.refresh()
    }

    Timer {
        id: focusTimer
        interval: 150
        onTriggered: {
            if (root.opened)
                search.forceActiveFocus()
        }
    }

    Component.onCompleted: {
        watchProc.running = true
        root.refresh()
    }

    Timer {
        id: watchRestartTimer
        interval: 2000
        onTriggered: watchProc.running = true
    }

    Process {
        id: watchProc
        command: [Theme.quickshellDir + "/clipboard-watch.sh"]
        onExited: function(code) {
            if (code !== 0)
                watchRestartTimer.start()
        }
    }

    Process {
        id: listProc
        command: ["sh", "-c", "command -v cliphist >/dev/null 2>&1 && cliphist list || true"]
        stdout: StdioCollector {
            id: listOut
            onStreamFinished: root.entries = listOut.text.trim().split("\n").filter(function(line) { return line.length > 0 })
        }
    }

    Process { id: copyProc }

    Text {
        id: label
        text: "󰅍"
        color: root.opened ? Theme.primary : Theme.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.bold: true

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                Theme.togglePanel("clipboard")
                if (root.opened)
                    root.refresh()
            }
        }
    }

    BarPopup {
        id: overlay
        opened: root.opened
        anchorItem: root
        anchorOffsetX: root.width - panelWidth
        panelWidth: 460
        panelHeight: Math.min(560, Math.max(300, content.implicitHeight + 32))
        animate: false
        onCloseRequested: Theme.closePanels()

        Column {
            id: content
            anchors.fill: parent
            anchors.margins: 16
            spacing: 9

            RowLayout {
                width: parent.width
                Text { text: "Clipboard history"; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: 15; font.bold: true; Layout.fillWidth: true }
                Text { text: root.entries.length + " items"; color: Theme.muted; font.family: Theme.fontFamily; font.pixelSize: 10 }
                Text {
                    text: "Delete all"
                    color: Theme.red
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.deleteAll()
                    }
                }
                Text {
                    text: "×"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 18
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Theme.closePanels()
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 36
                color: Theme.bg
                border.width: 1
                border.color: Theme.border
                TextInput {
                    id: search
                    anchors.fill: parent
                    anchors.margins: 9
                    color: Theme.fg
                    selectionColor: Theme.cyan
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    clip: true
                    text: root.query
                    onTextChanged: root.query = text
                    focus: root.opened
                    Keys.onEscapePressed: Theme.closePanels()
                    Keys.onReturnPressed: {
                        if (root.filteredEntries.length > 0)
                            root.copyEntry(root.filteredEntries[0])
                    }
                }
                Text { anchors.right: parent.right; anchors.rightMargin: 9; anchors.verticalCenter: parent.verticalCenter; visible: !search.text; text: "Search history…"; color: Theme.muted; font.family: Theme.fontFamily; font.pixelSize: 10 }
            }

                Flickable {
                    width: parent.width
                    height: parent.height - y
                    contentWidth: width
                    contentHeight: list.implicitHeight
                    clip: true
                    Column {
                        id: list
                        width: parent.width
                        spacing: 2
                        Repeater {
                            model: root.filteredEntries
                            Rectangle {
                                id: rowItem
                                required property string modelData
                                width: list.width
                                height: 34
                                color: hover.hovered ? Theme.surfaceHover : "transparent"

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.copyEntry(rowItem.modelData)
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 7
                                    anchors.rightMargin: 7
                                    spacing: 6
                                    Text {
                                        text: rowItem.modelData.replace(/^[^\t ]+[\t ]/, "")
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 10
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        Layout.preferredWidth: copyLabel.implicitWidth + 10
                                        Layout.fillHeight: true
                                        color: "transparent"
                                        Text {
                                            id: copyLabel
                                            anchors.centerIn: parent
                                            text: "Copy"
                                            color: Theme.primary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 10
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.copyEntry(rowItem.modelData)
                                        }
                                    }
                                    Rectangle {
                                        Layout.preferredWidth: deleteLabel.implicitWidth + 10
                                        Layout.fillHeight: true
                                        color: "transparent"
                                        Text {
                                            id: deleteLabel
                                            anchors.centerIn: parent
                                            text: "Delete"
                                            color: Theme.red
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 10
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.deleteEntry(rowItem.modelData)
                                        }
                                    }
                                }
                                HoverHandler { id: hover }
                            }
                        }
                    }
                }
            }
        }

    Process { id: deleteProc }
    Process { id: wipeProc }
}

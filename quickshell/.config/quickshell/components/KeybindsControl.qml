import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    width: parent ? parent.width : 0
    implicitHeight: 38

    property var binds: []
    property bool opened: false
    property string query: ""
    signal keyboardRequested()

    onOpenedChanged: {
        if (opened) {
            root.query = ""
            focusTimer.restart()
        }
    }

    Timer {
        id: focusTimer
        interval: 150
        onTriggered: {
            if (root.opened)
                search.forceActiveFocus()
        }
    }

    readonly property var filteredBinds: {
        const needle = root.query.trim().toLowerCase()
        if (!needle)
            return root.binds
        return root.binds.filter(function(bind) {
            return (bind.key + " " + bind.action).toLowerCase().indexOf(needle) !== -1
        })
    }

    function parse(text) {
        const result = []
        for (const raw of text.split("\n")) {
            const line = raw.trim()
            if (!line.startsWith("bind="))
                continue

            const parts = line.slice(5).split(",")
            if (parts.length < 3)
                continue

            result.push({
                key: parts.slice(0, 2).join(" + "),
                action: parts.slice(2).join(",")
            })
        }
        root.binds = result
    }

    Component.onCompleted: configProc.running = true

    Process {
        id: configProc
        command: ["cat", Theme.mangoConfigFile]
        stdout: StdioCollector {
            id: configOut
            onStreamFinished: root.parse(configOut.text)
        }
    }

    Rectangle {
        anchors.fill: parent
        color: hover.hovered ? Theme.surfaceHover : "transparent"

        RowLayout {
            anchors.fill: parent
            spacing: 10

            Text {
                text: "󰌌"
                color: Theme.cyan
                font.family: Theme.fontFamily
                font.pixelSize: 16
            }

            Column {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: "Keybinds"
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.bold: true
                }

                Text {
                    text: root.binds.length + " shortcuts — click to search"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
            }

            Text {
                text: "Open 󰅂"
                color: Theme.cyan
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }
        }

        HoverHandler { id: hover }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                root.keyboardRequested()
                root.query = ""
                root.opened = true
            }
        }
    }

    PanelWindow {
        id: overlay
        anchors.top: true
        anchors.left: true
        anchors.right: true
        anchors.bottom: true
        exclusiveZone: 0
        color: "transparent"
        visible: root.opened
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.opened
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: Theme.bg
            opacity: 0.72
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.opened = false
        }

        Item {
            id: dialog
            anchors.centerIn: parent
            width: Math.min(620, parent.width - 40)
            height: Math.min(620, parent.height - 40)

            MouseArea {
                anchors.fill: parent
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.panelOpacity)
                border.width: 1
                border.color: Theme.border
            }

            Column {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                RowLayout {
                    width: parent.width

                    Column {
                        Layout.fillWidth: true
                        spacing: 3

                        Text {
                            text: "Keybinds"
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 20
                            font.bold: true
                        }

                        Text {
                            text: root.filteredBinds.length + " matching shortcuts"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    Text {
                        text: "×"
                        color: Theme.muted
                        font.pixelSize: 24

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.opened = false
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 40
                    color: Theme.bg
                    border.width: 1
                    border.color: Theme.border

                    TextInput {
                        id: search
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        color: Theme.fg
                        selectionColor: Theme.cyan
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        focus: root.opened
                        text: root.query
                        onTextChanged: root.query = text
                        Keys.onEscapePressed: root.opened = false
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text.length === 0
                        text: "Search key or action…"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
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
                            model: root.filteredBinds

                            Rectangle {
                                required property var modelData
                                width: list.width
                                height: 32
                                color: rowHover.hovered ? Theme.surfaceHover : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8

                                    Text {
                                        Layout.preferredWidth: 180
                                        text: modelData.key
                                        color: Theme.cyan
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.action
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                    }
                                }

                                HoverHandler { id: rowHover }
                            }
                        }
                    }
                }
            }
        }

        Shortcut {
            sequence: "Escape"
            enabled: root.opened
            onActivated: root.opened = false
        }
    }
}

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property bool opened: false
    property var files: []
    signal selected(string path)

    function load() {
        filesProc.running = false
        filesProc.running = true
    }

    Component.onCompleted: load()

    Process {
        id: filesProc
        command: [
            "sh", "-c",
            "find \"$HOME/Pictures\" -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \\) -print 2>/dev/null | sort"
        ]
        stdout: StdioCollector {
            id: filesOut
            onStreamFinished: root.files = filesOut.text.trim().split("\n").filter(function(path) { return path.length > 0 })
        }
    }

    PanelWindow {
        id: overlay
        anchors.top: true
        anchors.left: true
        anchors.right: true
        anchors.bottom: true
        exclusiveZone: 0
        visible: root.opened
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Shortcut {
            sequence: "Escape"
            enabled: root.opened
            onActivated: root.opened = false
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.bg
            opacity: 0.82
        }

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: Math.min(620, parent.width - 40)
            height: Math.min(620, parent.height - 40)
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.panelOpacity)
            border.width: 1
            border.color: Theme.border

            Column {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                RowLayout {
                    width: parent.width
                    Text {
                        text: "Choose profile picture"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    Text {
                        text: "×"
                        color: Theme.muted
                        font.pixelSize: 22
                        MouseArea { anchors.fill: parent; onClicked: root.opened = false }
                    }
                }

                Text {
                    text: root.files.length + " images found in Pictures"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }

                Flickable {
                    width: parent.width
                    height: parent.height - y
                    contentWidth: width
                    contentHeight: grid.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Grid {
                        id: grid
                        width: parent.width
                        columns: width > 500 ? 4 : 3
                        columnSpacing: 8
                        rowSpacing: 8

                        Repeater {
                            model: root.files

                            Rectangle {
                                required property string modelData
                                width: (grid.width - (grid.columns - 1) * 8) / grid.columns
                                height: 125
                                color: hover.hovered ? Theme.surfaceHover : Theme.bg
                                border.width: 1
                                border.color: hover.hovered ? Theme.primary : Theme.border

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 5
                                    spacing: 4
                                    Image {
                                        width: parent.width
                                        height: 92
                                        source: "file://" + modelData
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }
                                    Text {
                                        width: parent.width
                                        text: modelData.split("/").pop()
                                        color: Theme.fg
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 9
                                        elide: Text.ElideMiddle
                                    }
                                }
                                HoverHandler { id: hover }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selected(modelData)
                                        root.opened = false
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

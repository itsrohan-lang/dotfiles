import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Column {
    id: root
    width: parent ? parent.width : 0
    spacing: 4

    function launch(app) {
        launcher.command = ["flatpak", "run", app]
        launcher.startDetached()
    }

    Process {
        id: launcher
    }

    Text {
        text: "Applications"
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    Repeater {
        model: [
            { icon: "󰌪", name: "Bitwarden", detail: "Password manager", app: "com.bitwarden.desktop" },
            { icon: "󰐍", name: "LocalSend", detail: "Share files nearby", app: "org.localsend.localsend_app" }
        ]

        Rectangle {
            required property var modelData
            width: root.width
            height: 38
            color: hover.hovered ? Theme.surfaceHover : "transparent"

            RowLayout {
                anchors.fill: parent
                spacing: 10

                Text {
                    text: modelData.icon
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 17
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: modelData.name
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                    Text {
                        text: modelData.detail
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                Text {
                    text: "Open 󰅂"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
            }

            HoverHandler { id: hover }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.launch(modelData.app)
            }
        }
    }
}

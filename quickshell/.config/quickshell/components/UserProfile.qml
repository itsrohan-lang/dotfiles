import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts

PopupWindow {
    id: root

    required property Item anchorItem
    property bool opened: false
    property string uptime: "Loading…"
    property string storage: "Loading…"
    property string actionMessage: ""
    property string picture: ""
    readonly property string userName: Quickshell.env("USER") || "user"
    property string distroName: "Linux"
    readonly property string pictureFile: Theme.quickshellDir + "/profile-picture"

    function refreshStats() {
        uptimeProc.running = false
        storageProc.running = false
        uptimeProc.running = true
        storageProc.running = true
        pictureProc.running = false
        pictureProc.running = true
        distroProc.running = false
        distroProc.running = true
    }

    function powerAction(command) {
        root.actionMessage = "Running " + command + "…"
        powerProc.command = ["sh", "-c", command]
        powerProc.running = true
    }

    function choosePicture() {
        root.opened = false
        picturePicker.load()
        picturePicker.opened = true
    }

    function savePicture(url) {
        const path = url && url.toLocalFile
            ? url.toLocalFile()
            : url.toString().replace(/^file:\/\//, "")
        if (!path)
            return
        root.picture = path
        savePictureProc.command = [
            "sh", "-c", "mkdir -p \"$(dirname \"$2\")\"; printf '%s' \"$1\" > \"$2\"",
            "sh", path, root.pictureFile
        ]
        savePictureProc.running = true
    }

    visible: opened
    grabFocus: true
    color: "transparent"
    implicitWidth: panel.width
    implicitHeight: panel.height

    function toggle() {
        root.opened = !root.opened
    }

    anchor {
        window: root.anchorItem.QsWindow.window
        adjustment: PopupAdjustment.Slide
        gravity: Edges.Bottom | Edges.Left
        onAnchoring: {
            const pos = root.anchorItem.QsWindow.contentItem.mapFromItem(
                root.anchorItem, 0, root.anchorItem.height + 6
            )
            root.anchor.rect.x = Math.max(8, pos.x)
            root.anchor.rect.y = pos.y
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.opened
        onActivated: root.opened = false
    }

    Component.onCompleted: refreshStats()

    onOpenedChanged: {
        if (opened)
            refreshStats()
    }

    Process {
        id: uptimeProc
        command: [
            "sh", "-c",
            "awk '{s=int($1); d=int(s/86400); h=int((s%86400)/3600); m=int((s%3600)/60); if (d > 0) printf \"%dd %dh %dm\", d, h, m; else if (h > 0) printf \"%dh %dm\", h, m; else printf \"%dm\", m}' /proc/uptime"
        ]
        stdout: StdioCollector {
            id: uptimeOut
            onStreamFinished: root.uptime = uptimeOut.text.trim()
        }
    }

    Process {
        id: storageProc
        command: ["sh", "-c", "df -h /home | awk 'NR==2 {print $3 \" used of \" $2}'"]
        stdout: StdioCollector {
            id: storageOut
            onStreamFinished: root.storage = storageOut.text.trim()
        }
    }

    Process {
        id: powerProc
        onExited: function(code) {
            if (code !== 0)
                root.actionMessage = "Action unavailable"
        }
    }

    Process {
        id: pictureProc
        command: ["cat", root.pictureFile]
        stdout: StdioCollector {
            id: pictureOut
            onStreamFinished: root.picture = Theme.expandHome(pictureOut.text.trim())
        }
    }

    Process {
        id: distroProc
        command: ["sh", "-c", ". /etc/os-release 2>/dev/null; printf '%s' \"${PRETTY_NAME:-${NAME:-Linux}}\""]
        stdout: StdioCollector {
            id: distroOut
            onStreamFinished: {
                const name = distroOut.text.trim()
                if (name)
                    root.distroName = name
            }
        }
    }

    Process {
        id: savePictureProc
        onExited: function(code) {
            if (code === 0) {
                root.picture = ""
                pictureProc.running = true
                root.opened = true
            }
        }
    }

    FileDialog {
        id: pictureDialog
        title: "Choose profile picture"
        fileMode: FileDialog.OpenFile
        currentFolder: "file://" + Theme.homeDir + "/Pictures"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.gif)"]
        onAccepted: root.savePicture(pictureDialog.selectedFile)
    }

    ProfilePicturePicker {
        id: picturePicker
        onSelected: root.savePicture(path)
    }

    Rectangle {
        id: panel
        width: 280
        height: content.implicitHeight + 32
        radius: 0
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.panelOpacity)
        border.width: 1
        border.color: Theme.border
        opacity: root.opened ? 1 : 0
        scale: root.opened ? 1 : 0.96

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animationNormal
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Theme.animationNormal
                easing.type: Easing.OutCubic
            }
        }

        Column {
            id: content
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 16
            spacing: 10

            RowLayout {
                width: content.width

                Rectangle {
                    width: 54
                    height: 54
                    radius: 0
                    color: Theme.cyan

                    Image {
                        anchors.fill: parent
                        anchors.margins: 2
                        source: root.picture ? "file://" + root.picture : ""
                        fillMode: Image.PreserveAspectCrop
                        visible: root.picture.length > 0
                    }

                    Text {
                        anchors.centerIn: parent
                        text: root.userName.charAt(0).toUpperCase()
                        color: Theme.bg
                        font.family: Theme.fontFamily
                        font.pixelSize: 28
                        font.bold: true
                        visible: root.picture.length === 0
                    }
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 3

                    Text {
                        text: root.userName
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        font.bold: true
                    }

                    Text {
                        text: root.distroName
                        color: Theme.cyan
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                Text {
                    text: "×"
                    color: Theme.muted
                    font.pixelSize: 20

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.opened = false
                    }
                }
            }

            Text {
                text: "Change picture"
                color: Theme.cyan
                font.family: Theme.fontFamily
                font.pixelSize: 11

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.choosePicture()
                }
            }

            Rectangle {
                width: content.width
                height: 1
                color: Theme.border
            }

            RowLayout {
                width: content.width
                Text {
                    text: "󰥔"
                        color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                }
                Text {
                    Layout.fillWidth: true
                    text: "Session uptime"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
                Text {
                    Layout.preferredWidth: 90
                    Layout.maximumWidth: 90
                    text: root.uptime
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                }
            }

            RowLayout {
                width: content.width
                Text {
                    text: "󰋊"
                        color: Theme.secondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                }
                Text {
                    Layout.fillWidth: true
                    text: "Home storage"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }
                Text {
                    Layout.preferredWidth: 112
                    Layout.maximumWidth: 112
                    text: root.storage
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideLeft
                }
            }

            Text {
                width: content.width
                text: Theme.homeDir
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 10
                elide: Text.ElideMiddle
            }

            Rectangle {
                width: content.width
                height: 1
                color: Theme.border
            }

            Text {
                text: "Power"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }

            Grid {
                width: content.width
                columns: 2
                columnSpacing: 8
                rowSpacing: 8

                Repeater {
                    model: [
                        { label: "󰐥  Shutdown", command: "loginctl poweroff" },
                        { label: "󰜉  Reboot", command: "loginctl reboot" },
                        { label: "󰍃  Logout", command: "mmsg dispatch quit" },
                        { label: "󰌾  Lock", command: "swaylock -f -c 000000" }
                    ]

                    Rectangle {
                        required property var modelData
                        width: (content.width - 8) / 2
                        height: 30
                        radius: 0
                        color: powerHover.hovered ? Theme.surfaceHover : Theme.bg
                        border.width: 1
                        border.color: Theme.border

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }

                        HoverHandler { id: powerHover }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.powerAction(modelData.command)
                        }
                    }
                }
            }

            Text {
                visible: root.actionMessage.length > 0
                text: root.actionMessage
                color: Theme.yellow
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }
        }
    }
}

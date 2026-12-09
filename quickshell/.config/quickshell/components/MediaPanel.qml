import Quickshell
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts

PopupWindow {
    id: root

    required property Item anchorItem
    property bool opened: false

    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property bool available: player !== null
    readonly property string artUrl: available && player.trackArtUrl ? player.trackArtUrl : ""
    readonly property real progress: available && player.length > 0
        ? Math.max(0, Math.min(1, player.position / player.length))
        : 0

    function toggle() {
        root.opened = !root.opened
    }

    function fmtTime(seconds) {
        const total = Math.max(0, Math.floor(seconds || 0))
        return Math.floor(total / 60) + ":" + ("0" + (total % 60)).slice(-2)
    }

    visible: opened
    grabFocus: true
    color: "transparent"

    implicitWidth: panel.width
    implicitHeight: panel.height

    anchor {
        window: root.anchorItem.QsWindow.window
        adjustment: PopupAdjustment.Slide
        gravity: Edges.Bottom | Edges.Right

        onAnchoring: {
            const win = root.anchorItem.QsWindow.window
            const pos = root.anchorItem.QsWindow.contentItem.mapFromItem(
                root.anchorItem,
                root.anchorItem.width / 2 - panel.width / 2,
                root.anchorItem.height + 6
            )
            root.anchor.rect.x = Math.max(8, Math.min(pos.x, win.width - panel.width - 8))
            root.anchor.rect.y = pos.y
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.opened
        onActivated: root.opened = false
    }

    Rectangle {
        id: panel
        width: 340
        height: Math.min(content.implicitHeight + 32, 560)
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

                Text {
                    text: "Now Playing"
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.bold: true
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: "×"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 20

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.opened = false
                    }
                }
            }

            Rectangle {
                width: content.width
                height: 1
                color: Theme.border
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 190
                height: 190
                radius: 0
                color: Theme.surfaceHover

                Image {
                    id: art
                    anchors.fill: parent
                    source: root.artUrl
                    fillMode: Image.PreserveAspectCrop
                    visible: root.artUrl.length > 0
                }

                Text {
                    anchors.centerIn: parent
                    visible: !art.visible
                    text: "\uf001"
                    color: Theme.cyan
                    font.family: Theme.fontFamily
                    font.pixelSize: 54
                }
            }

            Text {
                width: content.width
                horizontalAlignment: Text.AlignHCenter
                text: root.available ? (root.player.trackTitle || "Unknown title") : "No player"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 16
                font.bold: true
                elide: Text.ElideRight
            }

            Text {
                width: content.width
                horizontalAlignment: Text.AlignHCenter
                text: {
                    if (!root.available)
                        return ""
                    const parts = []
                    if (root.player.trackArtist)
                        parts.push(root.player.trackArtist)
                    if (root.player.trackAlbum)
                        parts.push(root.player.trackAlbum)
                    return parts.join(" — ")
                }
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 12
                elide: Text.ElideRight
            }

            RowLayout {
                width: content.width
                spacing: 8

                Text {
                    text: root.fmtTime(root.available ? root.player.position : 0)
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }

                Rectangle {
                    id: progressTrack
                    Layout.fillWidth: true
                    height: 4
                    radius: 0
                    color: Theme.border

                    Rectangle {
                        width: progressTrack.width * root.progress
                        height: parent.height
                        radius: 0
                        color: Theme.cyan
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.available && root.player.canSeek
                        onPressed: mouse => {
                            root.player.position = Math.max(0, Math.min(1, mouse.x / progressTrack.width)) * root.player.length
                        }
                    }
                }

                Text {
                    text: root.fmtTime(root.available ? root.player.length : 0)
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
            }

            RowLayout {
                width: content.width
                spacing: 22
                Layout.alignment: Qt.AlignHCenter

                Item { Layout.fillWidth: true }

                Text {
                    visible: root.available && root.player.shuffleSupported
                    text: "\uf074"
                    color: root.available && root.player.shuffle ? Theme.cyan : Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 16

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.player.shuffle = !root.player.shuffle
                    }
                }

                Text {
                    visible: root.available && root.player.canGoPrevious
                    text: "\uf048"
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 18

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.player.previous()
                    }
                }

                Rectangle {
                    width: 42
                    height: 42
                    radius: 0
                    color: Theme.cyan

                    Text {
                        anchors.centerIn: parent
                        text: root.available && root.player.isPlaying ? "\uf04c" : "\uf04b"
                        color: Theme.bg
                        font.family: Theme.fontFamily
                        font.pixelSize: 17

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.available)
                                    root.player.togglePlaying()
                            }
                        }
                    }
                }

                Text {
                    visible: root.available && root.player.canGoNext
                    text: "\uf051"
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 18

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.player.next()
                    }
                }

                Text {
                    visible: root.available && root.player.loopSupported
                    text: "\uf079"
                    color: root.available && root.player.loopState !== MprisLoopState.None ? Theme.cyan : Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 16

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!root.available)
                                return
                            if (root.player.loopState === MprisLoopState.None)
                                root.player.loopState = MprisLoopState.Playlist
                            else if (root.player.loopState === MprisLoopState.Playlist)
                                root.player.loopState = MprisLoopState.Track
                            else
                                root.player.loopState = MprisLoopState.None
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            Text {
                width: content.width
                horizontalAlignment: Text.AlignHCenter
                text: root.available ? (root.player.identity || "") : ""
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 10
                elide: Text.ElideRight
            }
        }
    }
}

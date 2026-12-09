import QtQuick
import QtQuick.Layouts

Column {
    id: root
    spacing: 8

    signal browseRequested()

    readonly property int columns: 3
    readonly property real cellWidth: (root.width - (root.columns - 1) * 6) / root.columns

    function baseName(path) {
        if (!path)
            return "None"
        const parts = path.split("/")
        return parts[parts.length - 1]
    }

    RowLayout {
        width: root.width

        Text {
            text: "Wallpaper"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: true

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.browseRequested()
            }
        }

        Item { Layout.fillWidth: true }

        Text {
            text: Wallpaper.applying ? "Applying…" : root.baseName(Wallpaper.current)
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 10
            elide: Text.ElideRight
            Layout.maximumWidth: 140
        }

        Text {
            text: "Browse"
            color: Theme.cyan
            font.family: Theme.fontFamily
            font.pixelSize: 11

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.browseRequested()
            }
        }
    }

    Text {
        visible: Wallpaper.files.length === 0
        text: "No wallpapers in " + Wallpaper.dir
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    Grid {
        width: root.width
        columns: root.columns
        columnSpacing: 6
        rowSpacing: 6

        Repeater {
            model: Wallpaper.files

            Rectangle {
                id: tile
                required property string modelData

                readonly property string path: Wallpaper.dir + "/" + modelData
                readonly property bool selected: Wallpaper.current === tile.path

                width: root.cellWidth
                height: 82
                radius: 0
                color: tileHover.hovered ? Theme.surfaceHover : "transparent"
                border.width: 1
                border.color: tile.selected ? Theme.cyan : Theme.border

                Image {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 3
                    height: 58
                    source: "file://" + tile.path
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    opacity: status === Image.Ready ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 450
                            easing.type: Easing.InOutQuad
                        }
                    }
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 3
                    text: tile.modelData
                    color: tile.selected ? Theme.cyan : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                    elide: Text.ElideMiddle
                    horizontalAlignment: Text.AlignHCenter
                }

                Rectangle {
                    anchors.fill: parent
                    visible: Wallpaper.applying
                    color: Theme.bg
                    opacity: 0.72

                    Behavior on opacity {
                        NumberAnimation { duration: 220 }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "⟳"
                        color: Theme.cyan
                        font.pixelSize: 22
                        RotationAnimation on rotation {
                            running: Wallpaper.applying
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            duration: 900
                        }
                    }
                }

                HoverHandler { id: tileHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Wallpaper.apply(tile.path)
                }
            }
        }
    }
}

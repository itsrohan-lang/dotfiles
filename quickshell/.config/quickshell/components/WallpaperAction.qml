import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    width: parent ? parent.width : 0
    spacing: 10

    Text {
        text: "󰸉"
        color: Theme.cyan
        font.family: Theme.fontFamily
        font.pixelSize: 16
    }

    Column {
        Layout.fillWidth: true
        spacing: 1

        Text {
            text: "Wallpaper"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.bold: true
        }

        Text {
            text: "Apply a random wallpaper"
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }
    }

    Text {
        text: "Random"
        color: Theme.cyan
        font.family: Theme.fontFamily
        font.pixelSize: 11

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            enabled: Wallpaper.files.length > 0 && !Wallpaper.applying
            onClicked: {
                const index = Math.floor(Math.random() * Wallpaper.files.length)
                Wallpaper.apply(Wallpaper.dir + "/" + Wallpaper.files[index])
            }
        }
    }
}

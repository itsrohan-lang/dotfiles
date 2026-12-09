import Quickshell
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    spacing: 6

    signal clicked()

    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null
    readonly property bool available: player !== null
    readonly property bool playing: available && player.isPlaying

    readonly property string track: {
        if (!available)
            return ""
        const title = player.trackTitle || "Unknown title"
        return player.trackArtist ? player.trackArtist + " — " + title : title
    }

    visible: available

    Text {
        Layout.alignment: Qt.AlignVCenter
        text: "\uf001"
        color: Theme.cyan
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clicked()
        }
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: 260
        Layout.preferredWidth: implicitWidth
        text: root.track
        color: Theme.fg
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.clicked()
        }
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        visible: root.available && root.player.canGoPrevious
        text: "\uf048"
        color: Theme.blue
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.player.previous()
        }
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        visible: root.available && root.player.canTogglePlaying
        text: root.playing ? "\uf04c" : "\uf04b"
        color: Theme.green
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.player.togglePlaying()
        }
    }

    Text {
        Layout.alignment: Qt.AlignVCenter
        visible: root.available && root.player.canGoNext
        text: "\uf051"
        color: Theme.blue
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.player.next()
        }
    }
}

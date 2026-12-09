import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

Column {
    id: root
    spacing: 8

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property bool available: audio !== null
    readonly property int percent: available ? Math.round(audio.volume * 100) : 0
    readonly property bool muted: available ? audio.muted : false

    // The default sink is tracked by raw pointer internally, so it must be
    // explicitly referenced before its audio properties become available.
    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    function setVolume(x, w) {
        if (!available)
            return
        root.audio.volume = Math.max(0, Math.min(1, x / w))
    }

    RowLayout {
        width: root.width

        Text {
            text: "Volume"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: true
        }

        Item { Layout.fillWidth: true }

        Text {
            text: root.available ? root.percent + "%" : "—"
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
    }

    RowLayout {
        width: root.width
        spacing: 10

        Text {
            text: !root.available ? "\uf026" : (root.muted ? "\uf026" : (root.audio.volume < 0.5 ? "\uf027" : "\uf028"))
            color: !root.available || root.muted ? Theme.muted : Theme.cyan
            font.family: Theme.fontFamily
            font.pixelSize: 16

            MouseArea {
                anchors.fill: parent
                enabled: root.available
                cursorShape: Qt.PointingHandCursor
                onClicked: root.audio.muted = !root.audio.muted
            }
        }

        Rectangle {
            id: track
            Layout.fillWidth: true
            height: 6
            radius: 0
            color: Theme.border

            Rectangle {
                width: track.width * (root.available ? root.audio.volume : 0)
                height: parent.height
                radius: parent.radius
                color: root.muted ? Theme.muted : Theme.cyan
            }

            Rectangle {
                width: 12
                height: 12
                radius: 0
                visible: root.available
                color: Theme.cyan
                x: Math.max(0, Math.min(track.width - width, track.width * (root.available ? root.audio.volume : 0) - width / 2))
                anchors.verticalCenter: parent.verticalCenter
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.available
                onPressed: mouse => root.setVolume(mouse.x, track.width)
                onPositionChanged: mouse => {
                    if (pressed)
                        root.setVolume(mouse.x, track.width)
                }
            }
        }
    }

    Text {
        visible: !root.available
        text: "No audio device available"
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }
}

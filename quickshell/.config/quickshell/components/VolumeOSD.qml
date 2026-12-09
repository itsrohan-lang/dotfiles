import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusiveZone: 0
    implicitHeight: 70
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    property int percent: 0
    property bool muted: false
    property bool shown: false
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    property real lastVolume: -1
    property bool lastMuted: false

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

    function refresh() {
        stateProc.running = false
        stateProc.running = true
    }

    function show(value, isMuted) {
        root.percent = Math.max(0, Math.min(100, Number(value)))
        root.muted = isMuted === true || isMuted === "true"
        root.shown = true
        hideTimer.restart()
    }

    Timer {
        id: hideTimer
        interval: 1400
        onTriggered: root.shown = false
    }

    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            if (!root.audio)
                return
            const volume = root.audio.volume
            const mutedNow = root.audio.muted
            if (root.lastVolume < 0) {
                root.lastVolume = volume
                root.lastMuted = mutedNow
            } else if (Math.abs(root.lastVolume - volume) > 0.001 || root.lastMuted !== mutedNow) {
                root.lastVolume = volume
                root.lastMuted = mutedNow
                root.show(Math.round(volume * 100), mutedNow)
            }
        }
    }

    Process {
        id: stateProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]
        stdout: StdioCollector {
            id: stateOut
            onStreamFinished: {
                const text = stateOut.text.trim()
                const match = text.match(/Volume:\s+([0-9.]+)/)
                if (match)
                    root.show(Math.round(parseFloat(match[1]) * 100), text.indexOf("MUTED") >= 0)
            }
        }
    }

    Rectangle {
        visible: root.shown
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 18
        width: 280
        height: 42
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        RowLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 9

            Text {
                text: root.muted ? "󰖁" : "󰕾"
                color: root.muted ? Theme.muted : Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 16
            }

            Rectangle {
                Layout.fillWidth: true
                height: 7
                color: Theme.border
                Rectangle {
                    width: parent.width * root.percent / 100
                    height: parent.height
                    color: root.muted ? Theme.muted : Theme.primary
                }
            }

            Text {
                text: root.muted ? "Muted" : root.percent + "%"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 11
                Layout.preferredWidth: 45
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}

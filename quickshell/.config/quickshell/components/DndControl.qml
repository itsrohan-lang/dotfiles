import QtQuick
import QtQuick.Layouts

Column {
    id: root
    spacing: 6

    RowLayout {
        width: root.width
        spacing: 10

        Text {
            text: Notify.dnd ? "\uf1f6" : "\uf0f3"
            color: Notify.dnd ? Theme.yellow : Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 15
        }

        Column {
            spacing: 1
            Layout.fillWidth: true

            Text {
                text: "Do Not Disturb"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }

            Text {
                text: Notify.dnd ? "Popups silenced" : "Show notification popups"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }

        ToggleSwitch {
            checked: Notify.dnd
            onToggled: Notify.setDnd(!Notify.dnd)
        }
    }
}

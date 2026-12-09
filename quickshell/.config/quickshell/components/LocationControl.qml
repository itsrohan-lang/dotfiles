import QtQuick
import QtQuick.Layouts

Column {
    id: root
    spacing: 6

    RowLayout {
        width: root.width
        spacing: 10

        Text {
            text: "\uf124"
            color: Privacy.locationEnabled ? Theme.yellow : Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 15
        }

        Column {
            spacing: 1
            Layout.fillWidth: true

            Text {
                text: "Location"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }

            Text {
                text: Privacy.locationEnabled ? "Location access monitoring on" : "Location access monitoring off"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }

        ToggleSwitch {
            checked: Privacy.locationEnabled
            onToggled: Privacy.setLocationEnabled(!Privacy.locationEnabled)
        }
    }
}

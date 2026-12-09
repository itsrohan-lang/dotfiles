import Quickshell
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts

Column {
    id: root
    spacing: 6

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: Bluetooth.devices.values.filter(d => (d.name || d.deviceName) && (d.paired || d.connected))

    function toggleDevice(device) {
        if (!device)
            return
        if (device.connected)
            device.disconnect()
        else if (device.paired)
            device.connect()
        else
            device.pair()
    }

    RowLayout {
        width: root.width

        Text {
            text: "Bluetooth"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: true
        }

        Item { Layout.fillWidth: true }

        ToggleSwitch {
            checked: root.adapter ? root.adapter.enabled : false
            enabled: root.adapter !== null
            onToggled: root.adapter.enabled = !root.adapter.enabled
        }
    }

    Text {
        visible: root.adapter === null
        text: "No Bluetooth adapter detected"
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    Text {
        visible: root.adapter !== null && !root.adapter.enabled
        text: "Bluetooth is off"
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    Repeater {
        model: root.adapter && root.adapter.enabled ? root.devices : []

        Rectangle {
            required property var modelData

            width: root.width
            height: 38
            radius: 0
            color: deviceHover.hovered ? Theme.surfaceHover : "transparent"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 8

                Text {
                    text: "\uf293"
                    color: modelData.connected ? Theme.cyan : Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: modelData.name || modelData.deviceName || "Unknown device"
                        elide: Text.ElideRight
                        color: modelData.connected ? Theme.green : Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    Text {
                        text: modelData.connected ? "Connected" : (modelData.paired ? "Paired" : "Available")
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                Text {
                    visible: modelData.batteryAvailable
                    text: Math.round((modelData.battery || 0) * 100) + "%"
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
            }

            HoverHandler { id: deviceHover }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleDevice(modelData)
            }
        }
    }
}

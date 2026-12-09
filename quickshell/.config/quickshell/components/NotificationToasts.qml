import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root

    anchors.top: true
    anchors.right: true
    margins {
        top: Theme.barHeight + 8
        right: 8
    }
    implicitWidth: 340
    implicitHeight: column.implicitHeight
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    visible: Notify.toasts.length > 0

    Column {
        id: column
        width: root.width
        spacing: 8

        Repeater {
            model: Notify.toasts

            Rectangle {
                id: toast
                required property var modelData

                readonly property var notification: modelData.notification
                readonly property bool critical: notification
                    && notification.urgency === NotificationUrgency.Critical

                width: column.width
                height: body.implicitHeight + 20
                radius: 0
                color: Theme.surface
                border.width: 1
                border.color: toast.critical ? Theme.red : Theme.border

                Column {
                    id: body
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 3

                    RowLayout {
                        width: body.width

                        Text {
                            Layout.fillWidth: true
                            text: toast.notification ? (toast.notification.appName || "Notification") : ""
                            color: toast.critical ? Theme.red : Theme.cyan
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }

                        Text {
                            text: "×"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                        }
                    }

                    Text {
                        width: body.width
                        text: toast.notification ? (toast.notification.summary || "") : ""
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                        wrapMode: Text.Wrap
                        visible: text.length > 0
                    }

                    Text {
                        width: body.width
                        text: toast.notification ? (toast.notification.body || "") : ""
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                        visible: text.length > 0
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Notify.removeToast(toast.modelData.id)
                }

                Timer {
                    interval: {
                        const timeout = toast.notification ? toast.notification.expireTimeout : 0
                        return timeout > 0 ? Math.max(3000, timeout) : 5000
                    }
                    running: true
                    onTriggered: Notify.removeToast(toast.modelData.id)
                }
            }
        }
    }
}

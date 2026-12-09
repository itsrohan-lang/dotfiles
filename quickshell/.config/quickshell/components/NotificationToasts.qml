import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: root

    anchors.top: true
    anchors.right: true
    margins {
        top: Theme.barHeight + 8
        right: 8
    }
    implicitWidth: 350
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

            NotificationCard {
                id: toast
                required property var modelData

                width: column.width
                notification: modelData.notification
                baseColor: Theme.surface
                clickableCard: true
                onCardClicked: Notify.removeToast(toast.modelData.id)
                onCloseClicked: Notify.removeToast(toast.modelData.id)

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

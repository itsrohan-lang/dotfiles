import QtQuick
import QtQuick.Layouts

Column {
    id: root
    spacing: 6

    RowLayout {
        width: root.width

        Text {
            text: "Notifications"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: true
        }

        Item { Layout.fillWidth: true }

        Text {
            visible: Notify.items.length > 0
            text: "Clear all"
            color: Theme.cyan
            font.family: Theme.fontFamily
            font.pixelSize: 11

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Notify.clearAll()
            }
        }
    }

    Row {
        width: root.width
        spacing: 5
        visible: Notify.items.length > 0

        Repeater {
            model: Notify.categoryOrder

            Rectangle {
                required property string modelData
                readonly property bool selected: Notify.activeFilter === modelData
                readonly property int count: Notify.countFor(modelData)
                readonly property var meta: modelData === "all"
                    ? ({ shortLabel: "All", accent: Theme.primary })
                    : Notify.categoryMeta(modelData)

                implicitWidth: chipLabel.implicitWidth + 12
                implicitHeight: 22
                color: selected
                    ? Qt.rgba(meta.accent.r, meta.accent.g, meta.accent.b, 0.22)
                    : Theme.bg
                border.width: 1
                border.color: selected ? meta.accent : Theme.border

                Text {
                    id: chipLabel
                    anchors.centerIn: parent
                    text: meta.shortLabel + (count > 0 ? " " + count : "")
                    color: selected ? meta.accent : (count > 0 ? Theme.fg : Theme.muted)
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    font.bold: selected
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Notify.activeFilter = modelData
                }
            }
        }
    }

    Text {
        readonly property int visibleCount: Notify.filteredItems().length
        visible: visibleCount === 0
        text: Notify.items.length === 0 ? "No notifications" : "No notifications in this category"
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    Repeater {
        model: Notify.filteredItems()

        NotificationCard {
            required property var modelData

            width: root.width
            notification: modelData
            baseColor: hover.hovered ? Theme.surfaceHover : "transparent"
            showActions: true
            onCloseClicked: modelData.dismiss()

            HoverHandler { id: hover }
        }
    }
}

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

    Text {
        visible: Notify.items.length === 0
        text: "No notifications"
        color: Theme.muted
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    Repeater {
        model: Notify.items

        Rectangle {
            required property var modelData

            width: root.width
            height: card.implicitHeight + 16
            radius: 0
            color: hover.hovered ? Theme.surfaceHover : "transparent"
            border.width: 1
            border.color: Theme.border

            Column {
                id: card
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 8
                spacing: 2

                RowLayout {
                    width: card.width

                    Text {
                        Layout.fillWidth: true
                        text: modelData.appName || "Notification"
                        color: Theme.cyan
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }

                    Text {
                        text: "×"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 14

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: modelData.dismiss()
                        }
                    }
                }

                Text {
                    width: card.width
                    text: modelData.summary || ""
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.bold: true
                    wrapMode: Text.Wrap
                    visible: text.length > 0
                }

                Text {
                    width: card.width
                    text: modelData.body || ""
                    color: Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    visible: text.length > 0
                }

                Row {
                    spacing: 6
                    visible: modelData.actions && modelData.actions.length > 0

                    Repeater {
                        model: modelData.actions || []

                        Text {
                            required property var modelData

                            text: modelData.text
                            color: Theme.cyan
                            font.family: Theme.fontFamily
                            font.pixelSize: 11

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: modelData.invoke()
                            }
                        }
                    }
                }
            }

            HoverHandler { id: hover }
        }
    }
}

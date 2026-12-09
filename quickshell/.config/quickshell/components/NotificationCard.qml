import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    required property var notification
    property color baseColor: Theme.surface
    property bool showActions: false
    property bool clickableCard: false

    signal cardClicked()
    signal closeClicked()

    readonly property var meta: Notify.metaFor(root.notification)

    height: contentCol.implicitHeight + 18
    radius: 0
    color: root.baseColor
    border.width: 1
    border.color: root.meta.border

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        color: root.meta.tint
    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 3
        color: root.meta.accent
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.clickableCard
        cursorShape: root.clickableCard ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.cardClicked()
    }

    Column {
        id: contentCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 11
        anchors.rightMargin: 10
        anchors.topMargin: 9
        spacing: 3

        RowLayout {
            width: contentCol.width
            spacing: 6

            Text {
                text: root.meta.icon
                color: root.meta.accent
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }

            Text {
                Layout.fillWidth: true
                text: root.notification ? (root.notification.appName || "Notification") : ""
                color: root.meta.key === "normal" ? Theme.cyan : root.meta.accent
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.bold: true
                elide: Text.ElideRight
            }

            Rectangle {
                implicitWidth: badgeText.implicitWidth + 8
                implicitHeight: 15
                color: Qt.rgba(root.meta.accent.r, root.meta.accent.g, root.meta.accent.b, 0.18)
                border.width: 1
                border.color: root.meta.key === "normal" ? Theme.border : root.meta.accent

                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: root.meta.label
                    color: root.meta.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                    font.bold: true
                }
            }

            Text {
                text: "×"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 14

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeClicked()
                }
            }
        }

        Text {
            width: contentCol.width
            text: root.notification ? (root.notification.summary || "") : ""
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.bold: true
            wrapMode: Text.Wrap
            visible: text.length > 0
        }

        Text {
            width: contentCol.width
            text: root.notification ? (root.notification.body || "") : ""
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
            visible: root.showActions && root.notification && root.notification.actions && root.notification.actions.length > 0

            Repeater {
                model: (root.showActions && root.notification && root.notification.actions) ? root.notification.actions : []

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
}

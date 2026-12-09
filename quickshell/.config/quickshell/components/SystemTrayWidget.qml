import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick

Item {
    id: root

    property real screenWidth: 1920
    readonly property var items: SystemTray.items.values
    readonly property int itemCount: items.length
    readonly property real displayScale: Math.max(0.75, Math.min(1.25, screenWidth / 1920))
    readonly property int spacing: Math.max(1, Math.round(displayScale * 4) - Math.floor(itemCount / 8))
    readonly property int cellPadding: itemCount > 10 ? 1 : 2
    readonly property int iconSize: itemCount === 0 ? Math.round(20 * displayScale)
        : Math.max(10, Math.min(
            Math.round(20 * displayScale),
            Math.floor((screenWidth * 0.22 - (itemCount - 1) * spacing) / itemCount - 2 * cellPadding)
        ))

    visible: itemCount > 0
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    function iconSource(item) {
        const icon = item?.icon
        if (typeof icon !== "string" || icon.length === 0)
            return ""
        if (icon.includes("?path=")) {
            const parts = icon.split("?path=")
            if (parts.length !== 2)
                return icon
            return "file://" + parts[1] + "/" + parts[0].split("/").pop()
        }
        return icon.startsWith("/") ? "file://" + icon : icon
    }

    Row {
        id: row
        spacing: root.spacing

        Repeater {
            model: root.items

            delegate: Item {
                id: entry
                required property var modelData

                width: root.iconSize + root.cellPadding * 2
                height: width

                IconImage {
                    id: trayIcon
                    anchors.centerIn: parent
                    width: root.iconSize
                    height: root.iconSize
                    source: root.iconSource(entry.modelData)
                    asynchronous: true
                    smooth: true
                    mipmap: true
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: !trayIcon.visible
                    text: (entry.modelData.title || entry.modelData.id || "?").charAt(0).toUpperCase()
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.max(9, root.iconSize * 0.7)
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                    onClicked: event => {
                        const item = entry.modelData
                        if (event.button === Qt.MiddleButton) {
                            item.secondaryActivate()
                        } else if (event.button === Qt.LeftButton && !item.onlyMenu) {
                            item.activate()
                        } else if (item.hasMenu) {
                            const window = root.QsWindow?.window
                            if (!window)
                                return
                            const position = entry.mapToItem(null, 0, entry.height)
                            item.display(window, Math.round(position.x), Math.round(position.y))
                        }
                    }

                    onWheel: event => entry.modelData.scroll(event.angleDelta.y, false)
                }
            }
        }
    }
}

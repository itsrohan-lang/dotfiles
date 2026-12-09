import Quickshell
import QtQuick
import QtQuick.Layouts

PopupWindow {
    id: root

    required property Item anchorItem
    property bool opened: false

    visible: opened
    grabFocus: true
    color: "transparent"

    implicitWidth: panel.width
    implicitHeight: panel.height

    anchor {
        window: root.anchorItem.QsWindow.window
        adjustment: PopupAdjustment.Slide
        gravity: Edges.Bottom | Edges.Right

        onAnchoring: {
            const pos = root.anchorItem.QsWindow.contentItem.mapFromItem(
                root.anchorItem,
                root.anchorItem.width - root.width,
                root.anchorItem.height + 6
            )
            root.anchor.rect.x = Math.max(8, pos.x)
            root.anchor.rect.y = pos.y
        }
    }

    function toggle() {
        root.opened = !root.opened
    }

    Shortcut {
        sequence: "Escape"
        enabled: root.opened
        onActivated: root.opened = false
    }

    Rectangle {
        id: panel
        width: 400
        height: Math.min(content.implicitHeight + 32, 640)
        radius: 0
        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.panelOpacity)
        border.width: 1
        border.color: Theme.border
        opacity: root.opened ? 1 : 0
        scale: root.opened ? 1 : 0.96

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.animationNormal
                easing.type: Easing.OutCubic
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Theme.animationNormal
                easing.type: Easing.OutCubic
            }
        }

        Flickable {
            id: flick
            anchors.fill: parent
            anchors.margins: 16
            contentWidth: width
            contentHeight: content.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: content
                width: flick.width
                spacing: 12

                RowLayout {
                    width: content.width

                    Column {
                        spacing: 2

                        Text {
                            text: "Control Center"
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            font.bold: true
                        }

                        Text {
                            text: Qt.formatDate(new Date(), "dddd, MMMM d")
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "×"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 20

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.opened = false
                        }
                    }
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                NotificationList {
                    width: content.width
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                CalendarView {
                    width: content.width
                    onKeyboardRequested: root.opened = false
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                CalendarAccountsControl {
                    width: content.width
                    onKeyboardRequested: root.opened = false
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                ThemeModeControl {
                    width: content.width
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                AppsControl {
                    width: content.width
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                VolumeControl {
                    width: content.width
                }

                Rectangle {
                    width: content.width
                    height: brightnessControl.present ? 1 : 0
                    visible: brightnessControl.present
                    color: Theme.border
                }

                BrightnessControl {
                    id: brightnessControl
                    width: content.width
                }

                Rectangle {
                    width: content.width
                    height: brightnessControl.present ? 1 : 0
                    visible: brightnessControl.present
                    color: Theme.border
                }

                BluetoothControl {
                    width: content.width
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                DndControl {
                    width: content.width
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                WallpaperAction {
                    width: content.width
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                PowerProfileControl {
                    width: content.width
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                ScreenshotControl {
                    width: content.width
                    onCaptureRequested: root.opened = false
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                KeybindsControl {
                    width: content.width
                    onKeyboardRequested: root.opened = false
                }
            }
        }
    }

}

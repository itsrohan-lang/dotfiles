import Quickshell
import QtQuick
import QtQuick.Layouts

BarPopup {
    id: root

    opened: Theme.activePanel === "controlCenter"
    anchorOffsetX: root.anchorItem.width - panelWidth
    panelWidth: 400
    panelHeight: Math.min(content.implicitHeight + 32, 640)
    onCloseRequested: Theme.closePanels()

    function toggle() {
        Theme.togglePanel("controlCenter")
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
                            onClicked: Theme.closePanels()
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
                    onKeyboardRequested: Theme.closePanels()
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                CalendarAccountsControl {
                    width: content.width
                    onKeyboardRequested: Theme.closePanels()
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

                LocationControl {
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
                    onCaptureRequested: Theme.closePanels()
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.border
                }

                KeybindsControl {
                    width: content.width
                    onKeyboardRequested: Theme.closePanels()
                }
            }
        }

}

import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

PanelWindow {
    id: root

    anchors.top: true
    anchors.left: true
    anchors.right: true

    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, Theme.barOpacity)

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.padding
        anchors.rightMargin: Theme.padding
        spacing: 5

        Item {
            id: distroLogo
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20

            Image {
                id: distroLogoImage
                anchors.fill: parent
                source: "file:///usr/share/pixmaps/artixlinux-logo.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
                visible: false
            }

            MultiEffect {
                anchors.fill: distroLogoImage
                source: distroLogoImage
                visible: distroLogoImage.status === Image.Ready
                colorization: 1
                colorizationColor: Theme.cyan
            }

            Text {
                anchors.centerIn: parent
                visible: distroLogoImage.status !== Image.Ready
                text: "\uf303"
                color: Theme.cyan
                font.family: Theme.fontFamily
                font.pixelSize: 16
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: userProfile.toggle()
            }
        }

        Workspaces {
            Layout.alignment: Qt.AlignVCenter
            screenName: root.screen?.name ?? ""
        }

        Item { Layout.fillWidth: true }

        SystemStats {
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: "|"
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            Layout.alignment: Qt.AlignVCenter
        }

        LayoutWidget {
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: "|"
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            Layout.alignment: Qt.AlignVCenter
        }

        BackgroundAppsWidget {
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            text: "|"
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            Layout.alignment: Qt.AlignVCenter
        }

        ClipboardWidget {
            Layout.alignment: Qt.AlignVCenter
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: 16
            Layout.alignment: Qt.AlignVCenter
            color: Theme.muted
        }

        WifiQuickControl {
            Layout.alignment: Qt.AlignVCenter
        }

        BatteryWidget {
            Layout.alignment: Qt.AlignVCenter
        }

        Text {
            visible: Privacy.active
            Layout.alignment: Qt.AlignVCenter
            text: Privacy.microphone ? "\uf3c9" : (Privacy.camera ? "\uf03d" : "\uf124")
            color: Theme.yellow
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: true

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: controlCenter.toggle()
            }
        }

        Text {
            id: dndIndicator
            visible: Notify.dnd
            Layout.alignment: Qt.AlignVCenter
            text: "\uf1f6"
            color: Theme.yellow
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: true

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: controlCenter.toggle()
            }
        }

        Text {
            text: "|"
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            Layout.alignment: Qt.AlignVCenter
        }

        ClockWidget {
            id: clockWidget
            Layout.alignment: Qt.AlignVCenter
            active: controlCenter.opened
            onClicked: controlCenter.toggle()
        }
    }

    MediaPlayer {
        id: mediaPlayer
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        z: 1
        onClicked: mediaPanel.toggle()
    }

    ControlCenter {
        id: controlCenter
        anchorItem: clockWidget
    }

    MediaPanel {
        id: mediaPanel
        anchorItem: mediaPlayer
    }

    UserProfile {
        id: userProfile
        anchorItem: distroLogo
    }
}

import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts

PanelWindow {
    id: root
    readonly property real displayScale: Math.max(0.75, Math.min(1.25, (screen?.width ?? 1920) / 1920))
    readonly property int statusIconSize: Math.max(20, Math.min(26, Math.round(22 * displayScale)))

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
        spacing: Math.max(3, Math.min(8, Math.round((root.screen?.width ?? 1920) / 320)))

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

        SystemTrayWidget {
            Layout.alignment: Qt.AlignVCenter
            screenWidth: root.screen?.width ?? root.width
        }

        Item {
            id: privacyIndicator
            visible: Privacy.active
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: root.statusIconSize + 27
            implicitHeight: root.statusIconSize

            Image {
                id: privacyIcon
                width: root.statusIconSize
                height: root.statusIconSize
                source: Privacy.microphone
                    ? "file:///usr/share/icons/Adwaita/symbolic/devices/audio-input-microphone-symbolic.svg"
                    : Privacy.camera
                        ? "file:///usr/share/icons/Adwaita/symbolic/devices/camera-web-symbolic.svg"
                        : "file:///usr/share/icons/Adwaita/symbolic/status/location-services-active-symbolic.svg"
                fillMode: Image.PreserveAspectFit
                sourceSize.width: width
                sourceSize.height: height
                asynchronous: true
            }

            MultiEffect {
                anchors.fill: privacyIcon
                source: privacyIcon
                visible: privacyIcon.status === Image.Ready
                colorization: 1
                colorizationColor: Theme.yellow
            }

            Text {
                x: root.statusIconSize + 3
                anchors.verticalCenter: parent.verticalCenter
                text: Privacy.microphone ? "MIC" : (Privacy.camera ? "CAM" : "GPS")
                color: Theme.yellow
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: controlCenter.toggle()
            }
        }

        Item {
            id: dndIndicator
            visible: Notify.dnd
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: root.statusIconSize + 25
            implicitHeight: root.statusIconSize

            Image {
                id: dndIcon
                width: root.statusIconSize
                height: root.statusIconSize
                source: "file:///usr/share/icons/Adwaita/symbolic/status/notifications-disabled-symbolic.svg"
                fillMode: Image.PreserveAspectFit
                sourceSize.width: width
                sourceSize.height: height
                asynchronous: true
            }

            MultiEffect {
                anchors.fill: dndIcon
                source: dndIcon
                visible: dndIcon.status === Image.Ready
                colorization: 1
                colorizationColor: Theme.yellow
            }

            Text {
                x: root.statusIconSize + 3
                anchors.verticalCenter: parent.verticalCenter
                visible: dndIcon.status !== Image.Ready
                text: "DND"
                color: Theme.yellow
                font.family: Theme.fontFamily
                font.pixelSize: Math.max(8, root.statusIconSize * 0.55)
                font.bold: true
            }

            Text {
                x: root.statusIconSize + 3
                anchors.verticalCenter: parent.verticalCenter
                visible: dndIcon.status === Image.Ready
                text: "DND"
                color: Theme.yellow
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.bold: true
            }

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

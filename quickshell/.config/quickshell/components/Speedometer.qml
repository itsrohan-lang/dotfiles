import QtQuick
import QtQuick.Layouts

Item {
    id: root

    required property string title
    property real value: 0
    property color accent: Theme.cyan
    property real displayValue: value

    readonly property real scaleMbps: Math.max(
        100,
        Math.pow(10, Math.ceil(Math.log10(Math.max(value, 1))))
    )
    readonly property real progress: Math.min(displayValue / scaleMbps, 1)

    implicitWidth: 320
    implicitHeight: 310

    onValueChanged: displayValue = value
    Behavior on displayValue {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.92)
        border.width: 1
        border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.38)
    }

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 3
        radius: 2
        color: root.accent
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 4

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: root.title
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.bold: true
                font.letterSpacing: 1.4
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                width: 7
                height: 7
                radius: 4
                color: root.accent
            }

            Text {
                text: "LIVE"
                color: root.accent
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.bold: true
            }
        }

        Item { Layout.fillHeight: true }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 180

            Canvas {
                id: dial
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    const centerX = width / 2
                    const centerY = height - 12
                    const radius = Math.min(width / 2 - 30, height - 30)

                    ctx.lineWidth = 13
                    ctx.lineCap = "round"
                    ctx.strokeStyle = Theme.border
                    ctx.beginPath()
                    ctx.arc(centerX, centerY, radius, Math.PI, 2 * Math.PI)
                    ctx.stroke()

                    ctx.strokeStyle = root.accent
                    ctx.beginPath()
                    ctx.arc(centerX, centerY, radius, Math.PI, Math.PI + root.progress * Math.PI)
                    ctx.stroke()

                    for (let i = 0; i <= 40; ++i) {
                        const fraction = i / 40
                        const angle = Math.PI + fraction * Math.PI
                        const major = i % 4 === 0
                        const innerRadius = radius - (major ? 15 : 7)
                        ctx.lineWidth = major ? 2 : 1
                        ctx.strokeStyle = fraction >= 0.84 ? Theme.red : Theme.muted
                        ctx.beginPath()
                        ctx.moveTo(
                            centerX + Math.cos(angle) * innerRadius,
                            centerY + Math.sin(angle) * innerRadius
                        )
                        ctx.lineTo(
                            centerX + Math.cos(angle) * (radius - 2),
                            centerY + Math.sin(angle) * (radius - 2)
                        )
                        ctx.stroke()

                        if (i % 10 === 0) {
                            const labelRadius = radius - 30
                            const label = Math.round(root.scaleMbps * fraction).toString()
                            ctx.fillStyle = Theme.muted
                            ctx.font = "bold 9px sans-serif"
                            ctx.textAlign = "center"
                            ctx.textBaseline = "middle"
                            ctx.fillText(
                                label,
                                centerX + Math.cos(angle) * labelRadius,
                                centerY + Math.sin(angle) * labelRadius
                            )
                        }
                    }

                    const needleAngle = Math.PI + root.progress * Math.PI
                    ctx.lineWidth = 3
                    ctx.strokeStyle = root.accent
                    ctx.beginPath()
                    ctx.moveTo(centerX, centerY)
                    ctx.lineTo(
                        centerX + Math.cos(needleAngle) * radius * 0.69,
                        centerY + Math.sin(needleAngle) * radius * 0.69
                    )
                    ctx.stroke()

                    ctx.fillStyle = Theme.fg
                    ctx.beginPath()
                    ctx.arc(centerX, centerY, 6, 0, 2 * Math.PI)
                    ctx.fill()
                }

                Connections {
                    target: root
                    function onDisplayValueChanged() { dial.requestPaint() }
                    function onScaleMbpsChanged() { dial.requestPaint() }
                    function onAccentChanged() { dial.requestPaint() }
                }
            }

            Rectangle {
                id: readout
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 28
                width: 138
                height: 68
                radius: 8
                color: Theme.bg
                border.width: 1
                border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.45)

                Column {
                    anchors.centerIn: parent
                    spacing: 0

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.displayValue >= 1000
                            ? (root.displayValue / 1000).toFixed(2)
                            : root.displayValue.toFixed(1)
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 28
                        font.bold: true
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.displayValue >= 1000 ? "Gbps" : "Mbps"
                        color: root.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.bold: true
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "0 Mbps"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 9
            }

            Item { Layout.fillWidth: true }

            Text {
                text: root.scaleMbps + " Mbps"
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 9
            }
        }
    }
}

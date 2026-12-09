import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: root

    property bool opened: false
    property string query: ""
    property int selectedIndex: 0
    property bool previewLoading: false
    property var previewSwatches: [
        Theme.bg, Theme.surface, Theme.surfaceHover,
        Theme.cyan, Theme.blue, Theme.green,
        Theme.yellow, Theme.red, Theme.fg
    ]

    anchors.top: true
    anchors.left: true
    anchors.right: true
    anchors.bottom: true
    implicitWidth: 1366
    implicitHeight: 768
    exclusiveZone: 0
    color: "transparent"
    visible: opened
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.opened
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    readonly property var filteredFiles: {
        const needle = root.query.trim().toLowerCase()
        if (!needle)
            return Wallpaper.files
        return Wallpaper.files.filter(function(file) {
            return file.toLowerCase().indexOf(needle) !== -1
        })
    }
    readonly property string selectedFile: root.filteredFiles.length > 0
        ? root.filteredFiles[Math.min(root.selectedIndex, root.filteredFiles.length - 1)]
        : ""

    function close() {
        root.opened = false
        root.query = ""
        root.selectedIndex = 0
    }

    function applyFile(file) {
        if (!file)
            return
        Wallpaper.apply(Wallpaper.dir + "/" + file)
        root.close()
    }

    function applySelected() {
        if (root.filteredFiles.length > 0)
            root.applyFile(root.filteredFiles[root.selectedIndex])
    }

    function moveSelection(delta) {
        if (root.filteredFiles.length === 0)
            return
        root.selectedIndex = (root.selectedIndex + delta + root.filteredFiles.length)
            % root.filteredFiles.length
    }

    function moveVertical(delta) {
        if (root.filteredFiles.length === 0)
            return
        const columns = Math.max(2, Math.floor(grid.width / 220))
        root.selectedIndex = (root.selectedIndex + delta * columns + root.filteredFiles.length)
            % root.filteredFiles.length
    }

    function updatePreviewPalette() {
        if (!root.selectedFile)
            return
        root.previewLoading = true
        previewProc.command = [
            "sh", "-c",
            "exec \"$(command -v matugen || printf '%s' \"$HOME/.cargo/bin/matugen\")\" \"$@\"",
            "sh",
            "image",
            Wallpaper.dir + "/" + root.selectedFile,
            "-m", "dark",
            "--prefer", "saturation",
            "-j", "hex",
            "--dry-run"
        ]
        previewProc.running = true
    }

    onSelectedFileChanged: previewTimer.restart()

    onOpenedChanged: {
        if (opened) {
            Theme.closePanels()
            Wallpaper.refresh()
            root.query = ""
            root.selectedIndex = 0
            focusTimer.restart()
            previewTimer.restart()
        }
    }

    Timer {
        id: focusTimer
        interval: 150
        onTriggered: {
            if (root.opened)
                search.forceActiveFocus()
        }
    }

    Timer {
        id: previewTimer
        interval: 120
        onTriggered: root.updatePreviewPalette()
    }

    Process {
        id: previewProc
        stdout: StdioCollector {
            id: previewOut
            onStreamFinished: {
                try {
                    const data = JSON.parse(previewOut.text)
                    const c = data.colors
                    function value(name, fallback) {
                        return c && c[name] && c[name].default
                            ? c[name].default.color
                            : fallback
                    }
                    root.previewSwatches = [
                        value("background", Theme.bg),
                        value("surface", Theme.surface),
                        value("surface_container_high", Theme.surfaceHover),
                        value("primary", Theme.cyan),
                        value("secondary", Theme.blue),
                        value("tertiary", Theme.green),
                        value("secondary_container", Theme.yellow),
                        value("error", Theme.red),
                        value("on_surface", Theme.fg)
                    ]
                } catch (error) {
                    root.previewSwatches = [
                        Theme.bg, Theme.surface, Theme.surfaceHover,
                        Theme.cyan, Theme.blue, Theme.green,
                        Theme.yellow, Theme.red, Theme.fg
                    ]
                }
                root.previewLoading = false
            }
        }
    }

    Timer {
        interval: 1000
        running: root.opened && Wallpaper.files.length === 0
        repeat: true
        onTriggered: Wallpaper.refresh()
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        opacity: 0.96
    }

    Item {
        id: focusArea
        anchors.fill: parent
        focus: root.opened
        opacity: root.opened ? 1 : 0
        scale: root.opened ? 1 : 0.98

        Behavior on opacity {
            NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
        }

        Behavior on scale {
            NumberAnimation { duration: Theme.animationNormal; easing.type: Easing.OutCubic }
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.close()
                event.accepted = true
            } else if (event.key === Qt.Key_Down) {
                root.moveVertical(1)
                event.accepted = true
            } else if (event.key === Qt.Key_Right) {
                root.moveSelection(1)
                event.accepted = true
            } else if (event.key === Qt.Key_Up) {
                root.moveVertical(-1)
                event.accepted = true
            } else if (event.key === Qt.Key_Left) {
                root.moveSelection(-1)
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.applySelected()
                event.accepted = true
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: Math.max(24, Math.min(parent.width, parent.height) * 0.06)
            spacing: 18

            RowLayout {
                width: parent.width

                Column {
                    Layout.fillWidth: true
                    spacing: 4

                    Text {
                        text: "Choose wallpaper"
                        color: Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 24
                        font.bold: true
                    }

                    Text {
                        text: root.filteredFiles.length + " wallpapers  •  Enter apply  •  Esc close"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }

                Text {
                    text: "Random"
                    color: Theme.cyan
                    font.family: Theme.fontFamily
                    font.pixelSize: 12

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.filteredFiles.length > 0) {
                                root.selectedIndex = Math.floor(Math.random() * root.filteredFiles.length)
                            }
                        }
                    }
                }

                Rectangle {
                    width: 86
                    height: 32
                    color: root.selectedFile.length > 0 ? Theme.cyan : Theme.border

                    Text {
                        anchors.centerIn: parent
                        text: "Apply"
                        color: Theme.bg
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.bold: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.selectedFile.length > 0
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.applySelected()
                    }
                }

                Text {
                    text: "×"
                    color: Theme.muted
                    font.pixelSize: 28
                    leftPadding: 14

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 42
                radius: 0
                color: Theme.surface
                border.width: 1
                border.color: Theme.border

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12

                    Text {
                        text: "⌕"
                        color: Theme.cyan
                        font.pixelSize: 20
                    }

                    TextInput {
                        id: search
                        Layout.fillWidth: true
                        color: Theme.fg
                        selectionColor: Theme.cyan
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        clip: true
                        text: root.query
                        onTextChanged: {
                            root.query = text
                            root.selectedIndex = 0
                        }
                        Keys.onDownPressed: {
                            root.moveVertical(1)
                            event.accepted = true
                        }
                        Keys.onUpPressed: {
                            root.moveVertical(-1)
                            event.accepted = true
                        }
                        Keys.onReturnPressed: {
                            root.applySelected()
                            event.accepted = true
                        }
                    }

                    Text {
                        visible: search.text.length > 0
                        text: "clear"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: search.clear()
                        }
                    }
                }
            }

            RowLayout {
                width: parent.width
                height: 190
                spacing: 16

                Rectangle {
                    Layout.preferredWidth: 330
                    Layout.fillHeight: true
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.border

                    Image {
                        anchors.fill: parent
                        anchors.margins: 6
                        source: root.selectedFile.length > 0
                            ? "file://" + Wallpaper.dir + "/" + root.selectedFile
                            : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 34
                        color: Theme.bg
                        opacity: 0.9

                        Text {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            text: root.selectedFile || "No wallpaper selected"
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            elide: Text.ElideMiddle
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

                Column {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    Text {
                        text: root.previewLoading
                            ? "Generating color preview…"
                            : "Preview color scheme"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    Grid {
                        columns: 3
                        rowSpacing: 8
                        columnSpacing: 8

                        Repeater {
                            model: root.previewSwatches

                            Rectangle {
                                required property var modelData
                                width: 34
                                height: 34
                                color: modelData
                                border.width: 1
                                border.color: Theme.border
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        text: "Colors animate after applying"
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        wrapMode: Text.Wrap
                    }
                }
            }

            Flickable {
                width: parent.width
                height: Math.max(240, parent.height - y - 10)
                contentWidth: width
                contentHeight: grid.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Grid {
                    id: grid
                    width: parent.width
                    columns: Math.max(2, Math.floor(width / 220))
                    columnSpacing: 14
                    rowSpacing: 14

                    Repeater {
                        model: root.filteredFiles

                        Rectangle {
                            id: tile
                            required property string modelData
                            required property int index

                            readonly property string path: Wallpaper.dir + "/" + modelData
                            readonly property bool selected: index === root.selectedIndex
                            readonly property bool active: Wallpaper.current === tile.path

                            width: (grid.width - (grid.columns - 1) * grid.columnSpacing)
                                / grid.columns
                            height: 150
                            radius: 0
                            color: tile.selected ? Theme.surfaceHover : Theme.surface
                            border.width: tile.selected || tile.active ? 2 : 1
                            border.color: tile.selected
                                ? Theme.cyan
                                : (tile.active ? Theme.green : Theme.border)

                            Image {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 5
                                height: parent.height - 34
                                source: "file://" + tile.path
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 30
                                color: Theme.surface
                                opacity: 0.94

                                Text {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    text: tile.modelData
                                    color: tile.selected ? Theme.cyan : Theme.fg
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    elide: Text.ElideMiddle
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }

                            Text {
                                visible: tile.active
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 9
                                text: "✓"
                                color: Theme.green
                                font.pixelSize: 18
                                font.bold: true
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.selectedIndex = tile.index
                                }
                                onEntered: root.selectedIndex = tile.index
                            }
                        }
                    }
                }
            }
        }
    }
}

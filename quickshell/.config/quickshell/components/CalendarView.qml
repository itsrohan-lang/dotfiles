import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts

Column {
    id: root
    spacing: 6

    property date today: new Date()
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()
    property bool expanded: false
    property var events: []
    signal keyboardRequested()

    function loadEvents() {
        eventsProc.running = false
        eventsProc.running = true
    }

    function deleteEvent(event) {
        deleteProc.command = [
            "python3", Theme.calendarSyncScript,
            "delete-local-event", event.summary, event.date
        ]
        deleteProc.running = true
    }

    Component.onCompleted: loadEvents()

    Timer {
        interval: 30000
        running: true
        repeat: true
        onTriggered: root.loadEvents()
    }

    Process {
        id: eventsProc
        command: ["python3", "-c", "import json,os; p=os.path.join(os.environ.get('XDG_CONFIG_HOME') or os.path.expanduser('~/.config'), 'quickshell', 'calendar-events.json'); print(open(p).read() if os.path.exists(p) else '[]')"]
        stdout: StdioCollector {
            id: eventsOut
            onStreamFinished: {
                try {
                    root.events = JSON.parse(eventsOut.text)
                } catch (error) {
                    root.events = []
                }
            }
        }
    }

    Process {
        id: deleteProc
        onExited: root.loadEvents()
    }

    readonly property int firstWeekday: (new Date(root.viewYear, root.viewMonth, 1).getDay() + 6) % 7
    readonly property int daysInMonth: new Date(root.viewYear, root.viewMonth + 1, 0).getDate()
    readonly property date weekStart: {
        const d = new Date(root.today)
        const offset = (d.getDay() + 6) % 7
        d.setDate(d.getDate() - offset)
        d.setHours(0, 0, 0, 0)
        return d
    }

    function dayAt(i) {
        const d = i - root.firstWeekday + 1
        return d >= 1 && d <= root.daysInMonth ? d : 0
    }

    function weekDayAt(i) {
        const d = new Date(root.weekStart)
        d.setDate(d.getDate() + i)
        return d
    }

    function shiftMonth(delta) {
        const d = new Date(root.viewYear, root.viewMonth + delta, 1)
        root.viewYear = d.getFullYear()
        root.viewMonth = d.getMonth()
    }

    function resetToday() {
        root.today = new Date()
        root.viewYear = root.today.getFullYear()
        root.viewMonth = root.today.getMonth()
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.today = new Date()
    }

    Row {
        width: root.width
        spacing: 4

        Text {
            width: 24
            visible: root.expanded
            text: "‹"
            color: Theme.blue
            font.family: Theme.fontFamily
            font.pixelSize: 20
            horizontalAlignment: Text.AlignHCenter

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.shiftMonth(-1)
            }
        }

        Text {
            width: root.expanded ? root.width - 84 : root.width - 32
            text: Qt.formatDate(new Date(root.viewYear, root.viewMonth, 1), "MMMM yyyy")
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: true
            horizontalAlignment: Text.AlignHCenter

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.resetToday()
            }
        }

        Text {
            width: 24
            visible: root.expanded
            text: "›"
            color: Theme.blue
            font.family: Theme.fontFamily
            font.pixelSize: 20
            horizontalAlignment: Text.AlignHCenter

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.shiftMonth(1)
            }
        }

        Text {
            width: 24
            text: root.expanded ? "⌃" : "⌄"
            color: Theme.cyan
            font.family: Theme.fontFamily
            font.pixelSize: 14
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.expanded = !root.expanded
                    if (root.expanded)
                        root.resetToday()
                }
            }
        }
    }

    // Compact week strip shown when the calendar is collapsed.
    Row {
        width: root.width
        visible: !root.expanded

        Repeater {
            model: 7

            Column {
                required property int index

                readonly property date day: root.weekDayAt(index)
                readonly property bool isToday: {
                    const t = root.today
                    return t.getFullYear() === day.getFullYear()
                        && t.getMonth() === day.getMonth()
                        && t.getDate() === day.getDate()
                }

                width: root.width / 7
                spacing: 3

                Text {
                    width: parent.width
                    text: Qt.formatDate(parent.day, "ddd").slice(0, 2)
                    color: index >= 5 ? Theme.muted : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    horizontalAlignment: Text.AlignHCenter
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 26
                    height: 26
                    radius: 0
                    color: parent.isToday ? Theme.cyan : "transparent"
                    border.width: parent.isToday ? 0 : 1
                    border.color: Theme.border

                    Text {
                        anchors.centerIn: parent
                        text: Qt.formatDate(parent.parent.day, "d")
                        color: parent.color === Theme.cyan ? Theme.bg : Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: parent.color === Theme.cyan
                    }
                }
            }
        }
    }

    // Detailed month view when expanded.
    Column {
        width: root.width
        visible: root.expanded
        spacing: 2

        Grid {
            width: root.width
            columns: 7

            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                Text {
                    required property string modelData
                    required property int index

                    width: root.width / 7
                    height: 18
                    text: modelData
                    color: index >= 5 ? Theme.muted : Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        Grid {
            width: root.width
            columns: 7
            rowSpacing: 2

            Repeater {
                model: 42

                Item {
                    required property int index

                    readonly property int day: root.dayAt(index)
                    readonly property bool isToday: day > 0
                        && root.today.getFullYear() === root.viewYear
                        && root.today.getMonth() === root.viewMonth
                        && root.today.getDate() === day

                    width: root.width / 7
                    height: 26

                    Rectangle {
                        anchors.centerIn: parent
                        width: 24
                        height: 24
                        radius: 0
                        color: isToday ? Theme.cyan : "transparent"
                    }

                    Text {
                        anchors.centerIn: parent
                        text: day > 0 ? day : ""
                        color: isToday ? Theme.bg : Theme.fg
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.bold: isToday
                    }
                }
            }
        }

        CalendarEventForm {
            width: root.width
            onKeyboardRequested: root.keyboardRequested()
            onEventAdded: root.loadEvents()
        }

        Text {
            visible: root.events.length > 0
            text: "Events"
            color: Theme.primary
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }

        Repeater {
            model: root.events.slice(0, 8)
            RowLayout {
                required property var modelData
                width: root.width
                Text {
                    text: modelData.date
                    color: Theme.secondary
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    Layout.preferredWidth: 82
                }
                Text {
                    text: modelData.summary
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Text {
                    visible: modelData.account === "Local calendar"
                    text: "×"
                    color: Theme.red
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.deleteEvent(modelData)
                    }
                }
            }
        }
    }
}

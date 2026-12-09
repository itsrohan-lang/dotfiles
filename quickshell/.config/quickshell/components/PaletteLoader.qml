pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root

    readonly property string colorFile: Theme.quickshellDir + "/matugen-colors.json"

    function reload() {
        reader.running = false
        reader.running = true
    }

    Component.onCompleted: reload()

    Process {
        id: reader
        command: ["cat", root.colorFile]
        stdout: StdioCollector {
            id: out
            onStreamFinished: ColorScheme.loadColors(out.text)
        }
    }
}

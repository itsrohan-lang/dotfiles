pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string dir: Theme.homeDir + "/Pictures/walls"
    readonly property string stateFile: Theme.quickshellDir + "/wallpaper.state"
    readonly property var imageExtensions: [".png", ".jpg", ".jpeg", ".webp", ".bmp"]

    property var files: []
    property string current: ""
    property bool applying: false

    function matugenCommand(path) {
        return [
            "sh", "-c",
            "cfg=\"${XDG_CONFIG_HOME:-$HOME/.config}\"; mode=$(cat \"$cfg/quickshell/theme-mode\" 2>/dev/null || echo dark); bin=$(command -v matugen || printf '%s' \"$HOME/.cargo/bin/matugen\"); \"$bin\" image \"$1\" -m \"$mode\"",
            "sh", path
        ]
    }

    function reloadClients() {
        reloadProc.command = [
            "sh", "-c",
            "cfg=\"${XDG_CONFIG_HOME:-$HOME/.config}\"; kitty @ set-colors --all --configured \"$cfg/kitty/current-theme.conf\" >/dev/null 2>&1 || true; mmsg dispatch reload_config >/dev/null 2>&1 || true"
        ]
        reloadProc.running = true
    }

    function setMode(value) {
        if (value !== "dark" && value !== "light")
            return
        modeProc.command = [Theme.quickshellDir + "/set-theme-mode.sh", value]
        modeProc.running = true
    }

    function isImage(name) {
        const lower = name.toLowerCase()
        return root.imageExtensions.some(function(ext) {
            return lower.endsWith(ext)
        })
    }

    function refresh() {
        listProc.running = false
        listProc.running = true
    }

    function detect() {
        detectProc.running = false
        detectProc.running = true
    }

    function apply(path) {
        if (!path || path.length === 0)
            return

        const previous = root.current
        root.current = path
        root.applying = true

        bgProc.command = [
            Theme.quickshellDir + "/wallpaper-transition.sh",
            previous,
            path
        ]
        bgProc.running = true

        saveProc.command = ["sh", "-c", "printf '%s' \"$1\" > \"$2\"", "sh", path, root.stateFile]
        saveProc.running = true

        matugenProc.command = root.matugenCommand(path)
        matugenProc.running = true
    }

    Component.onCompleted: refresh()

    Process {
        id: listProc
        command: ["sh", "-c", "ls -1 \"$1\" 2>/dev/null", "sh", root.dir]
        stdout: StdioCollector {
            id: listOut
            onStreamFinished: {
                const lines = listOut.text.split("\n")
                    .map(function(line) { return line.trim() })
                    .filter(function(line) { return line.length > 0 && root.isImage(line) })
                root.files = lines
            }
        }
    }

    Process {
        id: detectProc
        command: ["sh", "-c", "pgrep -a swaybg | head -n 1"]
        stdout: StdioCollector {
            id: detectOut
            onStreamFinished: {
                const line = detectOut.text.trim()
                const marker = " -i "
                const index = line.indexOf(marker)
                if (index !== -1) {
                    const path = line.slice(index + marker.length).trim().replace(/^\/\//, "/")
                    if (path)
                        root.current = path
                }
                stateProc.running = true
            }
        }
    }

    Process {
        id: stateProc
        command: ["cat", root.stateFile]
        stdout: StdioCollector {
            id: stateOut
            onStreamFinished: {
                const saved = Theme.expandHome(stateOut.text.trim())
                if (saved.length > 0 && saved !== root.current) {
                    root.apply(saved)
                    return
                }

                if (root.current) {
                    matugenProc.command = root.matugenCommand(root.current)
                    matugenProc.running = true
                }
            }
        }
    }

    Process {
        id: bgProc
    }

    Process {
        id: saveProc
    }

    Process {
        id: matugenProc
        onExited: {
            root.applying = false
            PaletteLoader.reload()
            root.reloadClients()
        }
    }

    Process {
        id: modeProc
        onExited: {
            PaletteLoader.reload()
            root.reloadClients()
        }
    }

    Process {
        id: reloadProc
    }
}

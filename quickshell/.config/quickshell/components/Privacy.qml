pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Scope {
    id: root

    property bool camera: false
    property bool microphone: false
    property bool location: false
    property bool locationEnabled: true
    readonly property bool active: camera || microphone || location
    property string cameraApp: ""
    property string microphoneApp: ""
    property string locationApp: ""

    property var _cameraAppsPrev: []
    property var _microphoneAppsPrev: []
    property var _notifyQueue: []

    function setLocationEnabled(enabled) {
        root.locationEnabled = enabled
        locationProc.running = enabled
        if (!enabled) {
            root.location = false
            root.locationApp = ""
        }
    }

    function sendNotification(kind, appName) {
        var title = appName ? appName : "An application"
        var body
        var category
        if (kind === "camera") {
            body = title + " is using your camera."
            category = "privacy.camera"
        } else if (kind === "microphone") {
            body = title + " is using your microphone."
            category = "privacy.microphone"
        } else {
            body = title + " is requesting your location."
            category = "privacy.location"
        }
        root._notifyQueue.push([
            "gdbus", "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", "org.freedesktop.Notifications.Notify",
            "Privacy", "0", "", body,
            "Hardware access is active.", "[]",
            "{'urgency': <byte 1>, 'category': <'" + category + "'>}",
            "5000"
        ])
        root.drainNotifyQueue()
    }

    function drainNotifyQueue() {
        if (notifyProc.running || root._notifyQueue.length === 0)
            return
        notifyProc.command = root._notifyQueue.shift()
        notifyProc.running = true
    }

    function handleLocationEvent(line) {
        var event
        try {
            event = JSON.parse(line)
        } catch (e) {
            console.warn("Privacy: could not parse location monitor event")
            return
        }
        if (!event || !event.apps || typeof event.apps.length !== "number") {
            console.warn("Privacy: invalid location monitor event")
            return
        }

        root.location = event.apps.length > 0
        root.locationApp = event.apps.join(", ")
        if (event.event === "start")
            root.sendNotification("location", event.app)
    }

    function _newSubjects(currentList, previousList) {
        var added = []
        for (var i = 0; i < currentList.length; ++i) {
            if (previousList.indexOf(currentList[i]) === -1)
                added.push(currentList[i])
        }
        return added
    }

    function updateFromJson(text) {
        var data
        try {
            data = JSON.parse(text)
        } catch (e) {
            return
        }
        if (!data || typeof data !== "object")
            return

        var cameraList = Array.isArray(data.camera) ? data.camera : []
        var micList = Array.isArray(data.microphone) ? data.microphone : []

        var newCameras = root._newSubjects(cameraList, root._cameraAppsPrev)
        var newMics = root._newSubjects(micList, root._microphoneAppsPrev)

        root.camera = cameraList.length > 0
        root.microphone = micList.length > 0
        root.cameraApp = cameraList.join(", ")
        root.microphoneApp = micList.join(", ")

        for (var i = 0; i < newCameras.length; ++i)
            root.sendNotification("camera", newCameras[i])
        for (var j = 0; j < newMics.length; ++j)
            root.sendNotification("microphone", newMics[j])

        root._cameraAppsPrev = cameraList
        root._microphoneAppsPrev = micList
    }

    Component.onCompleted: refreshProc.running = true

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: refreshProc.running = true
    }

    Process {
        id: refreshProc
        command: ["python3", Theme.quickshellDir + "/privacy-location-monitor.py", "--check-media"]
        stdout: StdioCollector {
            id: refreshOut
            onStreamFinished: root.updateFromJson(refreshOut.text)
        }
    }

    Process {
        id: notifyProc
        onExited: root.drainNotifyQueue()
    }

    Process {
        id: locationProc
        running: root.locationEnabled
        command: ["python3", Theme.quickshellDir + "/privacy-location-monitor.py"]
        stdout: SplitParser {
            onRead: line => root.handleLocationEvent(line)
        }
        onExited: {
            if (root.locationEnabled)
                locationRestart.start()
        }
    }

    Timer {
        id: locationRestart
        interval: 2000
        onTriggered: {
            if (root.locationEnabled)
                locationProc.running = true
        }
    }
}

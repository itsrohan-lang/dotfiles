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

    property bool _cameraPrev: false
    property bool _microphonePrev: false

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
        notifyProc.command = [
            "gdbus", "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", "org.freedesktop.Notifications.Notify",
            "Privacy", "0", "", body,
            "Hardware access is active.", "[]",
            "{'urgency': <byte 1>, 'category': <'" + category + "'>}",
            "5000"
        ]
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

    function updateFromOutput(text) {
        var nextCamera = false
        var nextMicrophone = false
        var cameraNames = []
        var microphoneNames = []

        var lines = text ? text.split("\n") : []
        for (var i = 0; i < lines.length; ++i) {
            var line = lines[i].trim()
            if (line.startsWith("MIC\t")) {
                nextMicrophone = true
                var micName = line.slice(4).trim()
                if (micName && microphoneNames.indexOf(micName) === -1)
                    microphoneNames.push(micName)
            } else if (line.startsWith("CAM\t")) {
                nextCamera = true
                var camName = line.slice(4).trim()
                if (camName && cameraNames.indexOf(camName) === -1)
                    cameraNames.push(camName)
            }
        }

        root.microphone = nextMicrophone
        root.camera = nextCamera
        root.microphoneApp = microphoneNames.join(", ")
        root.cameraApp = cameraNames.join(", ")

        if (root.camera && !root._cameraPrev)
            root.sendNotification("camera", root.cameraApp)
        if (root.microphone && !root._microphonePrev)
            root.sendNotification("microphone", root.microphoneApp)

        root._cameraPrev = root.camera
        root._microphonePrev = root.microphone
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
        command: [
            "python3", "-c",
            "import glob,json,re,subprocess\n" +
            "try:\n" +
            " d=json.loads(subprocess.check_output(['pw-dump'],text=True,stderr=subprocess.DEVNULL))\n" +
            "except Exception:\n" +
            " d=[]\n" +
            "clients={}\n" +
            "for o in d:\n" +
            " if o.get('type')=='PipeWire:Interface:Client':\n" +
            "  p=o.get('info',{}).get('props',{})\n" +
            "  clients[o.get('id')]=p.get('application.name') or p.get('app.name') or p.get('node.name') or 'Application'\n" +
            "mics=set()\n" +
            "for o in d:\n" +
            " if o.get('type')!='PipeWire:Interface:Node': continue\n" +
            " i=o.get('info',{})\n" +
            " p=i.get('props',{})\n" +
            " cls=p.get('media.class','')\n" +
            " if i.get('state')=='running' and (cls=='Audio/Source' or cls=='Stream/Input/Audio' or cls=='Audio/Duplex'):\n" +
            "  name=clients.get(p.get('client.id')) or p.get('application.name') or p.get('node.description') or p.get('node.name') or 'Application'\n" +
            "  mics.add(str(name))\n" +
            "for name in sorted(mics): print('MIC\\t'+name)\n" +
            "for dev in glob.glob('/dev/video*'):\n" +
            " try:\n" +
            "  out=subprocess.check_output(['fuser','-v',dev],stderr=subprocess.STDOUT,text=True)\n" +
            " except Exception:\n" +
            "  continue\n" +
            " pids=set(re.findall(r'\\b(\\d+)\\b',out))\n" +
            " for pid in sorted(pids,key=int):\n" +
            "  try:\n" +
            "   name=subprocess.check_output(['ps','-p',pid,'-o','comm='],text=True).strip() or 'Application'\n" +
            "  except Exception:\n" +
            "   name='Application'\n" +
            "  print('CAM\\t'+name)\n"
        ]
        stdout: StdioCollector {
            id: refreshOut
            onStreamFinished: root.updateFromOutput(refreshOut.text)
        }
    }

    Process {
        id: notifyProc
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

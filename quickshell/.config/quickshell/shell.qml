import Quickshell
import Quickshell.Io
import QtQuick
import "components"

Scope {
    id: shell

    Component.onCompleted: {
        PaletteLoader.reload()
        Wallpaper.refresh()
        Wallpaper.detect()
    }

    Notifications {}

    NotificationToasts {}

    VolumeOSD {
        id: volumeOsd
    }

    BrightnessOSD {
        id: brightnessOsd
    }

    IpcHandler {
        target: "volume"

        function show() {
            volumeOsd.refresh()
        }
    }

    IpcHandler {
        target: "brightness"

        function show() {
            brightnessOsd.refresh()
        }
    }

    WallpaperPicker {
        id: wallpaperPicker
    }

    IpcHandler {
        target: "wallpaper"

        function toggle() {
            wallpaperPicker.opened = !wallpaperPicker.opened
        }

        function open() {
            wallpaperPicker.opened = true
        }

        function close() {
            wallpaperPicker.close()
        }
    }

    Bar {}
}

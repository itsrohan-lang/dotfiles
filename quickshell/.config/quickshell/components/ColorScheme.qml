pragma Singleton

import QtQuick

QtObject {
    id: root

    property bool ready: false

    function loadColors(text) {
        if (!text || text.length === 0)
            return false

        var c
        try {
            c = JSON.parse(text)
        } catch (e) {
            console.warn("Palette: could not parse matugen-colors.json")
            return false
        }

        if (!c || typeof c !== "object")
            return false

        if (c.background) Theme.bg = c.background
        if (c.onBackground) Theme.fg = c.onBackground
        else if (c.onSurface) Theme.fg = c.onSurface
        if (c.onSurfaceVariant) Theme.muted = c.onSurfaceVariant
        if (c.surface) Theme.surface = c.surface
        if (c.surfaceHigh) Theme.surfaceHover = c.surfaceHigh
        if (c.outlineVariant) Theme.border = c.outlineVariant
        else if (c.outline) Theme.border = c.outline
        if (c.primary) {
            Theme.primary = c.primary
            Theme.cyan = c.primary
        }
        if (c.onPrimary) Theme.onAccent = c.onPrimary
        if (c.secondary) {
            Theme.secondary = c.secondary
            Theme.blue = c.secondary
        }
        if (c.tertiary) {
            Theme.tertiary = c.tertiary
            Theme.green = c.tertiary
            Theme.yellow = c.tertiary
        }
        if (c.error) Theme.red = c.error

        root.ready = true
        return true
    }
}

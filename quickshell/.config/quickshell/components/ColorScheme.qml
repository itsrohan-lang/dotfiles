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
        }
        var bgColor = c.background ? Qt.color(c.background) : Theme.bg
        var isLight = (0.299 * bgColor.r + 0.587 * bgColor.g + 0.114 * bgColor.b) > 0.5
        Theme.green = isLight ? "#2e7d32" : "#9ece6a"
        Theme.yellow = isLight ? "#b45309" : "#e0af68"
        if (c.error) Theme.red = c.error

        root.ready = true
        return true
    }
}

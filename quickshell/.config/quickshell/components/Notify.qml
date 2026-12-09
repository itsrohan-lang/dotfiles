pragma Singleton

import Quickshell.Services.Notifications
import QtQuick

QtObject {
    id: root

    property bool dnd: false
    property string activeFilter: "all"
    property var items: []
    property var toasts: []
    property int nextToastId: 0
    readonly property int maxItems: 50
    readonly property var categoryOrder: ["all", "alert", "warning", "completion", "normal"]

    function categoryFor(notification) {
        if (!notification)
            return "normal"

        var hints = notification.hints || ({})
        var hintCategory = String(hints.category || notification.category || "").toLowerCase()
        var summary = String(notification.summary || "").toLowerCase()
        var body = String(notification.body || "").toLowerCase()
        var text = summary + "\n" + body

        if (notification.urgency === NotificationUrgency.Critical
                || /(^|[.:_-])(error|alert|critical|failed|failure|bounced|security|fatal|crash)([.:_-]|$)/.test(hintCategory)
                || /\b(error|errors|failed|failure|fatal|crash|crashed|critical|alert|urgent|denied|blocked|unauthorized|panic|exception)\b|unable to |cannot |low battery|battery critical/.test(text))
            return "alert"

        if (/(^|[.:_-])(warn|warning|caution|privacy|removed|disconnected)([.:_-]|$)/.test(hintCategory)
                || /\b(warning|warn|caution|timeout|timed out|slow|retry|retrying|expiring|threshold|disconnected|deprecated|disk full|low space|high cpu|high memory)\b|using your (camera|microphone|mic|location)|is using (the )?(camera|microphone|mic|location)/.test(text))
            return "warning"

        if (/(^|[.:_-])(complete|completed|success|done|screenshot|added|connected)([.:_-]|$)/.test(hintCategory)
                || /\b(complete|completed|finished|done|success|succeeded|successful|saved|downloaded|uploaded|installed|updated|connected|ready|exported|built|passed|captured)\b|copied to clipboard/.test(text))
            return "completion"

        return "normal"
    }

    function categoryMeta(category) {
        if (category === "alert") {
            return {
                key: "alert",
                label: "ALERT",
                shortLabel: "Alert",
                icon: "\uf06a",
                accent: Theme.red,
                border: Theme.red,
                tint: Qt.rgba(Theme.red.r, Theme.red.g, Theme.red.b, 0.14)
            }
        }
        if (category === "warning") {
            return {
                key: "warning",
                label: "WARN",
                shortLabel: "Warn",
                icon: "\uf071",
                accent: Theme.yellow,
                border: Theme.yellow,
                tint: Qt.rgba(Theme.yellow.r, Theme.yellow.g, Theme.yellow.b, 0.14)
            }
        }
        if (category === "completion") {
            return {
                key: "completion",
                label: "DONE",
                shortLabel: "Done",
                icon: "\uf058",
                accent: Theme.green,
                border: Theme.green,
                tint: Qt.rgba(Theme.green.r, Theme.green.g, Theme.green.b, 0.14)
            }
        }
        return {
            key: "normal",
            label: "OK",
            shortLabel: "OK",
            icon: "\uf0f3",
            accent: Theme.cyan,
            border: Theme.border,
            tint: "transparent"
        }
    }

    function metaFor(notification) {
        return categoryMeta(categoryFor(notification))
    }

    function countFor(category) {
        if (category === "all")
            return root.items.length
        var count = 0
        for (var i = 0; i < root.items.length; ++i) {
            if (categoryFor(root.items[i]) === category)
                count++
        }
        return count
    }

    function filteredItems() {
        if (root.activeFilter === "all")
            return root.items
        return root.items.filter(function(n) {
            return categoryFor(n) === root.activeFilter
        })
    }

    function add(notification) {
        if (root.items.indexOf(notification) !== -1)
            return

        notification.tracked = true
        notification.closed.connect(function() {
            root.remove(notification)
        })

        var list = [notification].concat(root.items)
        while (list.length > root.maxItems) {
            var dropped = list.pop()
            dropped.dismiss()
        }
        root.items = list

        if (!root.dnd)
            root.addToast(notification)
    }

    function addToast(notification) {
        var id = root.nextToastId++
        root.toasts = root.toasts.concat([{ id: id, notification: notification }])
    }

    function removeToast(id) {
        root.toasts = root.toasts.filter(function(t) {
            return t.id !== id
        })
    }

    function remove(notification) {
        root.items = root.items.filter(function(n) {
            return n !== notification
        })
        root.toasts = root.toasts.filter(function(t) {
            return t.notification !== notification
        })
    }

    function dismiss(notification) {
        if (notification)
            notification.dismiss()
    }

    function clearAll() {
        var copy = root.items.slice()
        root.items = []
        root.toasts = []
        for (var i = 0; i < copy.length; ++i)
            copy[i].dismiss()
    }

    function setDnd(value) {
        if (root.dnd === value)
            return
        root.dnd = value
        if (value)
            root.toasts = []
    }
}

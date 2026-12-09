pragma Singleton

import QtQuick

QtObject {
    id: root

    property bool dnd: false
    property var items: []
    property var toasts: []
    property int nextToastId: 0
    readonly property int maxItems: 50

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

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Notification daemon (replaces dunst/mako). Every notification goes to the
// history; popups show unless Do Not Disturb is on (critical ones always show).
Singleton {
    id: root

    readonly property var list: server.trackedNotifications.values
    readonly property int count: list.length
    property var popups: []
    property var arrived: ({})          // id -> ms timestamp
    readonly property bool dnd: saved.dnd

    function setDnd(on) { saved.dnd = on; stateFile.writeAdapter() }
    function hidePopup(n) { popups = popups.filter(p => p !== n) }
    function clearAll() { for (const n of list.slice()) n.dismiss() }
    function init() {}

    function ago(n) {
        const t = arrived[n.id]
        if (!t) return ""
        const m = Math.floor((Date.now() - t) / 60000)
        return m < 1 ? "now" : m < 60 ? m + "m" : Math.floor(m / 60) + "h"
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true
            const a = Object.assign({}, root.arrived)
            a[n.id] = Date.now()
            root.arrived = a
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.popups = [n, ...root.popups].slice(0, 4)
            n.closed.connect(() => root.hidePopup(n))
        }
    }

    FileView {
        id: stateFile
        path: Quickshell.statePath("notifications.json")
        blockLoading: true
        printErrors: false
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        adapter: JsonAdapter {
            id: saved
            property bool dnd: false
        }
    }
}

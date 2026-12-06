pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../config"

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

    // ── snooze one app: no popups until then (still in the panel) ──
    readonly property var snoozed: { now; const o = {}; for (const k in saved.snoozed) if (saved.snoozed[k] > Date.now()) o[k] = saved.snoozed[k]; return o }
    readonly property bool anySnoozed: Object.keys(snoozed).length > 0
    property real now: Date.now()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = Date.now() }
    function isSnoozed(app) { return (snoozed[app || "Other"] ?? 0) > Date.now() }
    function snooze(app, how) {
        let until
        if (how === "tomorrow") { const d = new Date(); d.setDate(d.getDate() + 1); d.setHours(8, 0, 0, 0); until = d.getTime() }
        else until = Date.now() + Number(how) * 60000
        const s = Object.assign({}, saved.snoozed); s[app || "Other"] = until
        saved.snoozed = s; stateFile.writeAdapter(); now = Date.now()
        popups = popups.filter(p => (p.appName || "Other") !== (app || "Other"))
    }
    function unsnooze(app) { const s = Object.assign({}, saved.snoozed); delete s[app || "Other"]; saved.snoozed = s; stateFile.writeAdapter(); now = Date.now() }
    function snoozeLabel(app) {
        const t = snoozed[app || "Other"]; if (!t) return ""
        const d = new Date(t), today = new Date()
        return "until " + (d.toDateString() === today.toDateString() ? "" : "tomorrow ") + Qt.formatTime(d, Config.o.clock24h ? "HH:mm" : "h:mm ap")
    }

    // ── the last 24 hours, kept after you clear them ──
    readonly property var history: { now; return saved.history.filter(h => Date.now() - h.t < 86400000) }
    function clearHistory() { saved.history = []; stateFile.writeAdapter() }
    function remember(n) {
        const h = saved.history.filter(x => Date.now() - x.t < 86400000)
        h.unshift({ app: n.appName || "Other", summary: n.summary || "", body: (n.body || "").replace(/<[^>]+>/g, "").slice(0, 400), icon: n.appIcon || "", t: Date.now() })
        saved.history = h.slice(0, 300)
        stateFile.writeAdapter()
    }

    // ── buttons that fit the content: open a link, copy a code or number ──
    function smart(n) {
        const text = ((n?.summary ?? "") + " " + (n?.body ?? "")).replace(/<[^>]+>/g, " ")
        const out = []
        const url = text.match(/https?:\/\/[^\s"'<>)]+/)
        if (url) out.push({ icon: "open_in_new", label: "Open link", kind: "url", value: url[0] })
        const code = text.match(/(?:code|otp|pin|verification|verify|token)[^0-9]{0,24}([0-9]{4,8})\b/i) ?? text.match(/\b([0-9]{6})\b/)
        if (code) out.push({ icon: "pin", label: "Copy " + code[1], kind: "copy", value: code[1] })
        const phone = (text.match(/\+?\d[\d\s-]{8,15}\d/g) ?? []).find(p => { const d = p.replace(/\D/g, ""); return d.length >= 10 && d.length <= 13 && !(code && d === code[1]) })
        if (phone) out.push({ icon: "call", label: "Copy number", kind: "copy", value: phone.trim() })
        return out
    }
    function runSmart(a) {
        if (a.kind === "url") Qt.openUrlExternally(a.value)
        else Quickshell.execDetached(["wl-copy", a.value])
    }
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
        inlineReplySupported: true

        onNotification: n => {
            n.tracked = true
            const a = Object.assign({}, root.arrived)
            a[n.id] = Date.now()
            root.arrived = a
            root.remember(n)
            if ((!root.dnd && !root.isSnoozed(n.appName)) || n.urgency === NotificationUrgency.Critical)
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
            property var snoozed: ({})        // app -> until (ms)
            property var history: []          // last 24 h

        }
    }
}

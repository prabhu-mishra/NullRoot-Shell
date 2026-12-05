pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Momo's tasks and reminders. Saved to ~/.local/state/nullroot/momo/tasks.json.
// A task: { id, title, notes, priority low|normal|high, due "YYYY-MM-DD[ HH:MM]",
//           done, createdAt, doneAt, reminded (0 | 1 = soon | 2 = due) }
// (Based on Momo's Cozy Tasks; same fields, so old lists import as they are.)
Singleton {
    id: root
    readonly property var all: data.tasks ?? []
    property int tick: 0                      // bumps every 30 s so "today" stays right
    readonly property string today: { tick; return dayKey(new Date()) }

    readonly property var active: all.filter(t => !t.done).sort(byDue)
    readonly property var todayList: { tick; return active.filter(t => !t.due || t.due.slice(0, 10) <= today).sort(byDue) }
    readonly property var upcoming: { tick; return active.filter(t => t.due && t.due.slice(0, 10) > today).sort(byDue) }
    readonly property var history: all.filter(t => t.done).sort((a, b) => b.doneAt - a.doneAt)
    readonly property var nextDue: { tick; return active.filter(t => t.due && t.due.length > 10 && dueMs(t) > Date.now()).sort(byDue)[0] ?? null }
    function isOverdue(t) { tick; return !t.done && !!t.due && dueMs(t) < Date.now() - (t.due.length > 10 ? 0 : 86400000) }

    signal completed(var task)
    signal dueSoon(var task)       // 5 minutes before a timed task
    signal dueNow(var task)

    // ── helpers ──
    function pad(n) { return String(n).padStart(2, "0") }
    function dayKey(d) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }
    function stamp(d, withTime) { return dayKey(d) + (withTime ? " " + pad(d.getHours()) + ":" + pad(d.getMinutes()) : "") }
    function dueMs(t) {
        if (!t.due) return Infinity
        const m = t.due.match(/^(\d{4})-(\d{2})-(\d{2})(?: (\d{2}):(\d{2}))?$/)
        if (!m) return Infinity
        return new Date(+m[1], +m[2] - 1, +m[3], +(m[4] ?? 23), +(m[5] ?? 59)).getTime()
    }
    function byDue(a, b) { return (dueMs(a) - dueMs(b)) || (a.createdAt - b.createdAt) }
    // "Today 17:30", "Tomorrow", "Mon 9 Dec 09:00"
    function dueText(t) {
        if (!t.due) return ""
        const ms = dueMs(t), d = new Date(ms)
        const time = t.due.length > 10 ? " " + t.due.slice(11) : ""
        const days = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - new Date(new Date().setHours(0, 0, 0, 0))) / 86400000)
        const day = days === 0 ? "Today" : days === 1 ? "Tomorrow" : days === -1 ? "Yesterday" : Qt.formatDate(d, "ddd d MMM")
        return day + time
    }

    // ── changes ──
    function save(list) { data.tasks = list; saveTimer.restart() }
    function add(title, due, priority, notes) {
        title = String(title ?? "").trim().slice(0, 180)
        if (!title) return null
        const t = { id: Date.now().toString(36) + Math.random().toString(36).slice(2, 6), title: title,
                    notes: String(notes ?? "").slice(0, 2000), priority: priority ?? "normal", due: due ?? "",
                    done: false, createdAt: Date.now(), doneAt: 0, reminded: 0 }
        save(all.concat([t]))
        return t
    }
    function update(id, changes) {
        const c = Object.assign({}, changes)
        if ("due" in c) c.reminded = 0
        save(all.map(t => t.id === id ? Object.assign({}, t, c) : t))
    }
    function toggle(id) {
        const t = all.find(x => x.id === id)
        if (!t) return
        update(id, { done: !t.done, doneAt: t.done ? 0 : Date.now() })
        if (!t.done) completed(t)
    }
    function remove(id) { save(all.filter(t => t.id !== id)) }
    function clearHistory() { save(all.filter(t => !t.done)) }
    function find(text, anyState) {
        const q = String(text).toLowerCase(), pool = anyState ? active.concat(history) : active
        return pool.find(t => t.title.toLowerCase() === q) ?? pool.find(t => t.title.toLowerCase().includes(q)) ?? null
    }

    // reminders
    Timer {
        interval: 30000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            root.tick++
            const now = Date.now()
            for (const t of root.active) {
                if (!t.due || t.due.length <= 10) continue
                const ms = root.dueMs(t)
                if (ms <= now && (t.reminded ?? 0) < 2 && now - ms < 6 * 3600000) { root.update(t.id, { reminded: 2 }); root.dueNow(t) }
                else if (ms > now && ms - now <= 5 * 60000 && (t.reminded ?? 0) < 1) { root.update(t.id, { reminded: 1 }); root.dueSoon(t) }
            }
        }
    }

    Timer { id: saveTimer; interval: 300; onTriggered: file.writeAdapter() }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/nullroot/momo/tasks.json"
        blockLoading: true
        printErrors: false
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        adapter: JsonAdapter { id: data; property var tasks: [] }
    }
}

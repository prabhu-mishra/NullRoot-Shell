pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Desktop widgets: which are on the wallpaper, where, and in which look.
// Saved to ~/.local/state/.../widgets.json.
Singleton {
    id: root

    // x < 0 counts from the right edge (x = -1: 60 px in from it).
    // Every kind a user can add, with its looks (first is the default).
    readonly property var kinds: builtinKinds.concat(Plugins.withPart("desktop").map(p => ({
        type: "plugin:" + p.id, name: p.name, icon: p.icon ?? "extension", styles: ["default"], plugin: p.id
    })))
    readonly property var builtinKinds: [
        { type: "clock",    name: "Clock",        icon: "schedule",       styles: ["digital", "stacked", "analog"] },
        { type: "calendar", name: "Calendar",     icon: "calendar_month", styles: ["month"] },
        { type: "media",    name: "Now playing",  icon: "music_note",     styles: ["card", "disc"] },
        { type: "system",   name: "System",       icon: "monitoring",     styles: ["rings", "bars"] },
        { type: "progress", name: "Day progress", icon: "hourglass_top",  styles: ["bars"] },
        { type: "battery",  name: "Battery",      icon: "battery_full",   styles: ["ring"] },
        { type: "note",     name: "Sticky note",  icon: "sticky_note_2",  styles: ["yellow", "primary", "tertiary"] }
    ]
    function kind(type) { return kinds.find(k => k.type === type) }

    readonly property var items: data.items ?? []
    // Widget ids. Reassigned only when widgets are added or removed, so moving
    // one or typing in a note doesn't rebuild the others.
    property var ids: []
    onItemsChanged: {
        const n = items.map(w => w.id)
        if (n.join("|") !== ids.join("|")) ids = n
    }
    function get(id) { return items.find(w => w.id === id) ?? null }

    function save(list) { data.items = list; saveTimer.restart() }

    function add(type, x, y) {
        const k = kind(type)
        if (!k) return
        const id = type + "-" + Date.now().toString(36)
        save([...items, { id, type, style: k.styles[0], x: x ?? 80, y: y ?? 80, text: "" }])
    }
    function remove(id) { save(items.filter(w => w.id !== id)) }
    function update(id, changes) {
        save(items.map(w => w.id === id ? Object.assign({}, w, changes) : w))
    }
    function cycleStyle(id) {
        const w = items.find(i => i.id === id)
        const st = kind(w?.type)?.styles ?? []
        if (st.length < 2) return
        update(id, { style: st[(st.indexOf(w.style) + 1) % st.length] })
    }
    function has(type) { return items.some(w => w.type === type) }
    function resetLayout() { save(defaultLayout) }

    readonly property var defaultLayout: [
        { id: "clock-1",    type: "clock",    style: "stacked", x: 56, y: 40,  text: "" },
        { id: "system-1",   type: "system",   style: "rings",   x: -1, y: 40,  text: "" },
        { id: "calendar-1", type: "calendar", style: "month",   x: -1, y: 200, text: "" }
    ]

    Timer { id: saveTimer; interval: 300; onTriggered: file.writeAdapter() }

    FileView {
        id: file
        path: Quickshell.statePath("widgets.json")
        blockLoading: true
        printErrors: false
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound) { data.items = root.defaultLayout; writeAdapter() }
        }
        adapter: JsonAdapter {
            id: data
            property var items: []
        }
    }
}

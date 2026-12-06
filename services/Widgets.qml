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
        { type: "clock",      name: "Clock",        icon: "schedule",        styles: ["digital", "stacked", "analog", "shape", "world", "pixel", "quote"],
          options: [
            { key: "marks", name: "Dial", styles: ["analog", "quote"], values: [{ v: "dots", label: "Dots" }, { v: "numbers", label: "Numbers" }, { v: "lines", label: "Lines" }, { v: "none", label: "Plain" }] },
            { key: "date", name: "Date", styles: ["analog", "quote", "shape"], values: [{ v: "none", label: "None" }, { v: "bubble", label: "Bubble" }, { v: "badge", label: "Turning badge" }] },
            { key: "seconds", name: "Seconds", styles: ["analog", "quote"], values: [{ v: false, label: "Off" }, { v: true, label: "On" }] }
          ] },
        { type: "calendar",   name: "Calendar",     icon: "calendar_month",  styles: ["month", "week", "today"] },
        { type: "media",      name: "Now playing",  icon: "music_note",      styles: ["card", "disc", "pill"] },
        { type: "system",     name: "System",       icon: "monitoring",      styles: ["rings", "bars", "graph"] },
        { type: "progress",   name: "Day progress", icon: "hourglass_top",   styles: ["bars", "rings", "year"] },
        { type: "battery",    name: "Battery",      icon: "battery_full",    styles: ["ring", "bar"] },
        { type: "note",       name: "Sticky note",  icon: "sticky_note_2",   styles: ["yellow", "primary", "tertiary"] },
        { type: "weather",    name: "Weather",      icon: "partly_cloudy_day", styles: ["now", "hourly", "week"] },
        { type: "sun",        name: "Sun",          icon: "wb_twilight",     styles: ["arc", "times"] },
        { type: "timer",      name: "Timer",        icon: "timer",           styles: ["ring", "cookie"] },
        { type: "todo",       name: "To-do",        icon: "checklist",       styles: ["list", "focus"] },
        { type: "network",    name: "Network",      icon: "network_check",   styles: ["graph", "compact"] },
        { type: "thermal",    name: "Temperature",  icon: "device_thermostat", styles: ["rings", "detail"] },
        { type: "photo",      name: "Photo",        icon: "photo",           styles: ["card", "polaroid", "shape"] },
        { type: "palette",    name: "Colours",      icon: "palette",         styles: ["shapes", "tones"] },
        { type: "lyrics",     name: "Lyrics",       icon: "lyrics",          styles: ["karaoke", "list"] },
        { type: "visualiser", name: "Visualiser",   icon: "graphic_eq",      styles: ["bars", "mirror", "wave", "ring", "dots", "aurora"] },
        { type: "github",     name: "GitHub",       icon: "commit",          styles: ["graph", "streak"] },
        { type: "fetch",      name: "System info",  icon: "terminal",        styles: ["card", "terminal"] },
        { type: "games",      name: "Games",        icon: "sports_esports",  styles: ["shelf", "hero"] },
        { type: "phone",      name: "Phone",        icon: "smartphone",      styles: ["card"] },
        { type: "toggles",    name: "Toggles",      icon: "toggle_on",       styles: ["shapes", "tiles"] },
        { type: "text",       name: "Text",         icon: "title",           styles: ["plain", "outline", "card"],
          options: [
            { key: "font", name: "Font", values: [{ v: "display", label: "Display" }, { v: "sans", label: "Sans" }, { v: "serif", label: "Serif" }, { v: "mono", label: "Mono" }, { v: "hand", label: "Hand" }] },
            { key: "tint", name: "Colour", values: [{ v: "primary", label: "Primary" }, { v: "tertiary", label: "Tertiary" }, { v: "white", label: "White" }, { v: "surface", label: "Text" }] },
            { key: "align", name: "Align", values: [{ v: "left", label: "Left" }, { v: "center", label: "Centre" }, { v: "right", label: "Right" }] }
          ] },
        { type: "sticker",    name: "Sticker",      icon: "add_reaction",    styles: ["plain", "round", "tilted"] },
        { type: "user",       name: "User card",    icon: "account_circle",  styles: ["card", "minimal"] }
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

    function add(type, x, y, style) {
        const k = kind(type)
        if (!k) return ""
        const id = type + "-" + Date.now().toString(36)
        save([...items, { id, type, style: style && k.styles.includes(style) ? style : k.styles[0], x: x ?? 80, y: y ?? 80, text: "" }])
        return id
    }

    // the gallery (widgets/Gallery.qml): widgets grouped the way people look for them
    readonly property var categories: [
        { id: "time",    name: "Clocks & time",   icon: "schedule",          types: ["clock", "calendar", "progress", "sun", "timer"] },
        { id: "weather", name: "Weather",         icon: "partly_cloudy_day", types: ["weather", "sun"] },
        { id: "music",   name: "Music",           icon: "music_note",        types: ["media", "lyrics", "visualiser"] },
        { id: "system",  name: "System",          icon: "monitoring",        types: ["system", "network", "thermal", "battery", "fetch"] },
        { id: "work",    name: "Get things done", icon: "checklist",         types: ["todo", "timer", "note", "text"] },
        { id: "you",     name: "Personal",        icon: "face",              types: ["user", "photo", "sticker", "palette", "github", "games"] },
        { id: "connect", name: "Phone & controls", icon: "smartphone",       types: ["phone", "toggles"] }
    ].concat(Plugins.withPart("desktop").length ? [{ id: "plugins", name: "Plugins", icon: "extension", types: Plugins.withPart("desktop").map(p => "plugin:" + p.id) }] : [])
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

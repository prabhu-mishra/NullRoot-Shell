pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// How Settings is arranged (sections and their pages), and the search over
// every setting in them. The list of settings is read from the pages by
// scripts/settings_index.py, so a new row is found without adding it here.
Singleton {
    id: root

    // ── sections → pages ──
    readonly property var sections: [
        { id: "home",    name: "Home",            icon: "home",                 sub: "Mode and quick switches",
          pages: [{ id: "home", name: "Home", icon: "home", file: "HomePage" }] },
        { id: "look",    name: "Look",            icon: "palette",              sub: "Theme, wallpaper, icons",
          pages: [{ id: "appearance", name: "Theme & colours", icon: "palette", file: "AppearancePage" },
                  { id: "wallpaper", name: "Wallpaper", icon: "wallpaper", file: "WallpaperPage" },
                  { id: "looks", name: "Icons & cursor", icon: "arrow_selector_tool", file: "LooksPage" },
                  { id: "lock", name: "Lock screen", icon: "lock", file: "LockPage" }] },
        { id: "panels",  name: "Bar & panels",    icon: "toolbar",              sub: "Notch, control centre",
          pages: [{ id: "bar", name: "Bar & notch", icon: "toolbar", file: "BarPage" },
                  { id: "controlcenter", name: "Control centre", icon: "tune", file: "ControlCenterPage" },
                  { id: "notifications", name: "Notifications", icon: "notifications", file: "NotificationsPage" }] },
        { id: "desktop", name: "Widgets & Momo",  icon: "widgets",              sub: "What sits on the desktop",
          pages: [{ id: "widgets", name: "Widgets", icon: "widgets", file: "WidgetsPage" },
                  { id: "companion", name: "Momo", icon: "pets", file: "CompanionPage" }] },
        { id: "win",     name: "Windows",         icon: "select_window",        sub: "Gaps, borders, blur",
          pages: [{ id: "windows", name: "Windows", icon: "select_window", file: "WindowsPage" }] },
        { id: "devices", name: "Screen & devices", icon: "devices",             sub: "Size, keyboard, battery",
          pages: [{ id: "display", name: "Screen", icon: "monitor", file: "DisplayPage" },
                  { id: "input", name: "Keyboard & mouse", icon: "keyboard", file: "InputPage" },
                  { id: "battery", name: "Power & battery", icon: "battery_full", file: "BatteryPage" }] },
        { id: "apps",    name: "Apps & accounts", icon: "apps",                 sub: "Default apps, logins",
          pages: [{ id: "defaultapps", name: "Default apps", icon: "apps", file: "DefaultAppsPage" },
                  { id: "webapps", name: "Web apps", icon: "captive_portal", file: "WebAppsPage" },
                  { id: "terminal", name: "Terminal", icon: "terminal", file: "TerminalPage" },
                  { id: "accounts", name: "Accounts", icon: "account_circle", file: "AccountsPage" }] },
        { id: "addons",  name: "Add-ons",         icon: "extension",            sub: "Get more, plugins",
          pages: [{ id: "market", name: "Marketplace", icon: "storefront", file: "MarketPage" },
                  { id: "plugins", name: "Plugins", icon: "extension", file: "PluginsPage" }] },
        { id: "system",  name: "System",          icon: "deployed_code_update", sub: "Updates, language, about",
          pages: [{ id: "system", name: "Updates & mode", icon: "deployed_code_update", file: "SystemPage" },
                  { id: "region", name: "Language & region", icon: "language", file: "RegionPage" },
                  { id: "about", name: "About", icon: "info", file: "AboutPage" }] }
    ]
    readonly property var pages: sections.reduce((all, s) => all.concat(s.pages), [])
    function page(id) { return pages.find(p => p.id === id) ?? pages[0] }
    function sectionOf(id) { return sections.find(s => s.pages.some(p => p.id === id)) ?? sections[0] }

    // ── open a page, at one setting ──
    signal ask(string text)                 // type this in the search box
    property var target: null               // { title, group }: Settings scrolls there and lights it up
    function go(pageId, title, group) {
        target = title ? { title: title, group: group ?? "" } : null
        Ui.openSettings(pageId)
    }
    function open(e) {
        if (!e) return
        if (e.act) { e.act(); return }
        if (e.plugin) Plugins.focusId = e.plugin
        go(e.page, e.type === "page" ? "" : e.title, e.group)
    }

    // ── the list ──
    property var entries: []
    function refresh() { if (!reader.running) reader.running = true }
    Process {
        id: reader
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/settings_index.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.entries = JSON.parse(text).map(e => root.ready(e)) }
                catch (e) { console.warn("settings search: " + e) }
            }
        }
    }
    // (no \p{L} here: this JavaScript engine doesn't know it)
    function words(s) { return String(s ?? "").toLowerCase().split(/[^a-z0-9+À-￿]+/).filter(w => w) }
    function ready(e) {
        const p = page(e.page)
        e.where = e.plugin ? (Plugins.find(e.plugin)?.name ?? e.plugin) + "  ·  plugin"
                           : p.name + (e.group && e.group !== e.title ? "  ›  " + e.group : "")
        e.icon = e.icon || (e.plugin ? (Plugins.find(e.plugin)?.icon ?? "extension") : p.icon)
        e._t = words(e.title); e._k = words(e.words); e._g = words((e.group ?? "") + " " + e.where); e._s = words(e.sub)
        return e
    }
    // pages, themes and plugins by name, and what lives in the control centre
    readonly property var extra: pages.filter(p => p.id !== "home").map(p => ready({ type: "page", page: p.id, title: p.name, words: p.id, group: sectionOf(p.id).name, icon: p.icon }))
        .concat(Themes.list.map(t => ready({ type: "theme", page: "appearance", title: t.name + " theme", words: "theme", sub: t.desc ?? "", group: "Themes", icon: t.icon || "palette", act: () => go("appearance", "") })))
        .concat(Plugins.enabled.filter(p => !!p.settings).map(p => ready({ type: "plugin", page: "plugins", plugin: p.id, title: p.name, words: "plugin settings", sub: p.description ?? "", icon: p.icon ?? "extension" })))
        .concat([["Wi-Fi", "wifi", "wifi internet network net hotspot"], ["Bluetooth", "bluetooth", "headphones earbuds pair"], ["Volume and sound", "volume_up", "audio speaker mic microphone output"], ["Brightness", "brightness_6", "screen light dim"]]
            .map(c => { const e = ready({ type: "cc", page: "controlcenter", title: c[0], words: c[2], icon: c[1], act: () => { Ui.settingsOpen = false; Ui.open("cc") } }); e.where = "Opens the control centre"; return e }))

    // other words people use for the same thing (Hindi ones in Latin letters too)
    readonly property var same: ({
        text: ["font"], font: ["text"], letters: ["text", "font"], likhai: ["text", "font"],
        big: ["size", "scale"], bigger: ["size", "scale"], small: ["size", "scale"], smaller: ["size", "scale"], zoom: ["size", "scale"], resolution: ["size", "screen"], bada: ["size"], chota: ["size"],
        colour: ["color", "colours"], color: ["colour", "colours"], colors: ["colours"], rang: ["colours"], black: ["dark"], white: ["dark", "light"], night: ["dark"],
        background: ["wallpaper"], photo: ["wallpaper"], picture: ["wallpaper"], dp: ["wallpaper"],
        charger: ["charge", "charging"], charging: ["charge"], limit: ["charge"], threshold: ["charge", "limit"],
        sound: ["volume"], awaaz: ["volume", "sound"], awaz: ["volume", "sound"], mute: ["volume", "silent"], dnd: ["silent"], disturb: ["silent"],
        transparent: ["opacity", "blur"], transparency: ["opacity", "blur"], glass: ["blur", "opacity"], round: ["corner"], rounded: ["corner"], space: ["gaps"], spacing: ["gaps"],
        fast: ["lite"], slow: ["lite"], laptop: ["computer", "lite"], computer: ["laptop"], lag: ["lite"], gaming: ["lite"],
        cursor: ["pointer"], mouse: ["pointer"], trackpad: ["touchpad"], scroll: ["scrolling"], keybind: ["shortcuts"], keybinds: ["shortcuts"], keys: ["shortcuts"], hotkey: ["shortcuts"], shortcut: ["shortcuts"],
        lockscreen: ["lock"], login: ["lock", "account"], password: ["lock", "login"], sleep: ["suspend"], timeout: ["after"], time: ["clock"], ghadi: ["clock"], tarikh: ["date"], mausam: ["weather"], bhasha: ["language"],
        animation: ["animations"], cat: ["momo"], pet: ["momo"], assistant: ["momo"], drive: ["google"], chrome: ["browser"], update: ["updates"], upgrade: ["updates"], version: ["updates", "about"], rollback: ["snapshots"], restore: ["snapshots"],
        dock: ["bar"], taskbar: ["bar"], panel: ["bar"], island: ["notch"], drag: ["dragging"], resize: ["size"]
    })
    readonly property var filler: ["the", "a", "my", "to", "of", "in", "on", "how", "change", "set", "setting", "settings", "ko", "ka", "ki", "ke", "karo", "kar", "karna", "kaise", "wala", "bro"]

    // one letter wrong, missing, extra or swapped
    function near(a, b) {
        if (a === b) return true
        if (Math.abs(a.length - b.length) > 1) return false
        let i = 0
        while (i < a.length && a[i] === b[i]) i++
        return a.slice(i + 1) === b.slice(i + 1) || a.slice(i) === b.slice(i + 1) || a.slice(i + 1) === b.slice(i)
            || (a[i] === b[i + 1] && a[i + 1] === b[i] && a.slice(i + 2) === b.slice(i + 2))
    }
    function hit(list, w) {
        let best = 0
        for (const x of list) {
            if (x === w) return 1
            if (x.startsWith(w)) best = Math.max(best, 0.8)
            else if (w.length > 2 && x.includes(w)) best = Math.max(best, 0.5)
        }
        return best
    }
    function scoreWord(e, w) {
        return Math.max(hit(e._t, w) * 10, hit(e._k, w) * 7, hit(e._g, w) * 4, hit(e._s, w) * 3)
    }
    function score(e, ws, q) {
        let sum = 0
        for (const w of ws) {
            const typo = w.length > 3 && !same.hasOwnProperty(w)
            let s = scoreWord(e, w)
            for (const o of (same.hasOwnProperty(w) ? same[w] : [])) s = Math.max(s, scoreWord(e, o) * 0.7)
            if (!s && typo && (e._t.some(x => near(x, w) || near(x.slice(0, w.length), w)) || e._k.some(x => near(x, w)))) s = 4
            if (!s && typo && e._g.some(x => near(x, w))) s = 2
            if (!s) return 0
            sum += s
        }
        const t = e.title.toLowerCase()
        if (t === q) sum += 12
        else if (t.startsWith(q + " ")) sum += 6
        else if (t.startsWith(q)) sum += 2
        if (e.type === "page" || e.type === "cc") sum += 3
        else if (e.type === "SettingGroup") sum -= 1
        if (e.plugin) sum -= 2
        return sum / Math.sqrt(ws.length) - e._t.length * 0.15
    }
    function search(text) {
        const q = text.trim().toLowerCase()
        let ws = words(q)
        if (!ws.length) return []
        const useful = ws.filter(w => !filler.includes(w))
        if (useful.length) ws = useful
        const seen = {}
        return extra.concat(entries).filter(e => !e.plugin || Plugins.isEnabled(e.plugin))
            .map(e => ({ e: e, s: score(e, ws, q) })).filter(r => r.s > 0)
            .sort((a, b) => b.s - a.s)
            .filter(r => { const k = r.e.page + "|" + (r.e.plugin ?? "") + "|" + r.e.title + "|" + (r.e.type === "SettingGroup" ? r.e.title : r.e.group); if (seen[k]) return false; seen[k] = true; return true })
            .slice(0, 30).map(r => r.e)
    }

    // ── switches that work right in the results ──
    function isSwitch(e) {
        return e.type === "SwitchRow" && !!e.key && !e.plugin && typeof Config.o[e.key] === "boolean" || e.type === "HyprSwitch" && !!e.option
    }
    function isOn(e) { return e.option ? !!HyprOpts.value(e.option, false) : Config.o[e.key] === true }
    function flip(e) { if (e.option) HyprOpts.set(e.option, !isOn(e)); else Config.set(e.key, !isOn(e)) }
}

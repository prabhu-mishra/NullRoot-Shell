pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// NullRoot plugin manager. A plugin is a folder in ~/.config/nullroot/plugins/
// with a plugin.json naming the parts it adds:
//   bar · desktop · controlCenter · launcher {file, trigger} · daemon · settings
// Nothing loads until you switch a plugin on (NullRoot Settings → Plugins).
// Every part gets a `plugin` object; see plugins/template/README.md.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("HOME") + "/.config/nullroot/plugins"
    readonly property string tool: Quickshell.shellDir + "/scripts/plugin.py"

    property var all: []            // every plugin.json found (broken ones carry .error)
    property bool scanned: false
    property bool busy: false
    property string message: ""     // last result of new / install / update / remove
    property bool messageIsError: false
    property var failed: ({})       // id -> true when a part failed to load

    // ── enabled + per-plugin settings, in plugins.json next to config.json ──
    readonly property var enabledIds: store.enabled ?? []
    function isEnabled(id) { return enabledIds.indexOf(id) !== -1 }
    function setEnabled(id, on) {
        const l = enabledIds.filter(i => i !== id)
        if (on) l.push(id)
        store.enabled = l
        if (on) { const f = Object.assign({}, failed); delete f[id]; failed = f }
        saveTimer.restart()
    }
    readonly property var enabled: all.filter(p => !p.error && isEnabled(p.id))
    function withPart(key) { return enabled.filter(p => !!p[key]) }

    function get(id, key, fallback) {
        const s = (store.settings ?? {})[id]
        return s && s[key] !== undefined ? s[key] : fallback
    }
    function set(id, key, value) {
        const all = Object.assign({}, store.settings ?? {})
        all[id] = Object.assign({}, all[id] ?? {})
        all[id][key] = value
        store.settings = all
        saveTimer.restart()
    }

    // URL of a part's QML file, or "" if the plugin has no such part
    function file(p, key) {
        const v = p?.[key]
        const f = typeof v === "string" ? v : v?.file
        return f ? "file://" + dir + "/" + p.id + "/" + f : ""
    }
    function find(id) { return all.find(p => p.id === id) ?? null }

    // The `plugin` object every part receives
    property var _apis: ({})
    function api(id) {
        if (_apis[id]) return _apis[id]
        const a = {
            id: id,
            dir: dir + "/" + id,
            get manifest() { return root.find(id) },
            get name() { return root.find(id)?.name ?? id },
            get icon() { return root.find(id)?.icon ?? "extension" },
            get daemon() { return root.instances[id + ":daemon"] ?? null },
            get: (key, fallback) => root.get(id, key, fallback),
            set: (key, value) => root.set(id, key, value),
            notify: (summary, body) => Quickshell.execDetached(["notify-send", "-a", root.find(id)?.name ?? id,
                                                               "-i", "application-x-addon", summary, body ?? ""]),
            notch: (icon, title, sub, warn) => root.notch(id, icon, title, sub, warn),
            exec: cmd => Quickshell.execDetached(cmd),
            openSettings: () => root.openSettings(id)
        }
        _apis[id] = a
        return a
    }
    // A few words in the notch or island; a notification when there isn't one to show it
    // in, and with Do not disturb on (it then waits quietly in the panel).
    function notch(id, icon, title, sub, warn) {
        if (Config.o.dynIsland && !Theme.barVertical && !LockState.locked && !Notifs.dnd)
            Ui.notchSay(icon || (find(id)?.icon ?? "extension"), title, sub ?? "", warn ?? false)
        else api(id).notify(title, sub)
    }
    // Open NullRoot Settings → Plugins with this plugin's settings unfolded
    property string focusId: ""
    function openSettings(id) { focusId = id; Ui.close(); Ui.openSettings("plugins") }

    function markFailed(id, why) {
        console.warn("Plugin", id, "failed to load:", why)
        const f = Object.assign({}, failed); f[id] = true; failed = f
    }

    // ── background parts: daemon + launcher providers ──
    property var instances: ({})     // "<id>:daemon" / "<id>:launcher" -> object
    readonly property var _headless: {
        const l = []
        for (const p of enabled) {
            if (p.daemon) l.push({ id: p.id, kind: "daemon", url: file(p, "daemon") })
            if (p.launcher) l.push({ id: p.id, kind: "launcher", url: file(p, "launcher") })
        }
        return l
    }
    Instantiator {
        model: root._headless
        delegate: LazyLoader {
            id: ll
            required property var modelData
            active: true
            source: modelData.url
            onItemChanged: {
                const key = modelData.id + ":" + modelData.kind
                const m = Object.assign({}, root.instances)
                if (item) {
                    if ("plugin" in item) item.plugin = root.api(modelData.id)
                    m[key] = item
                } else delete m[key]
                root.instances = m
            }
            // give it a moment (loading can finish a frame later), then report
            property Timer check: Timer {
                interval: 1500; running: true
                onTriggered: if (!ll.item) root.markFailed(ll.modelData.id, ll.modelData.url)
            }
        }
    }

    // ── launcher: "<trigger><text>" asks that plugin for items ──
    readonly property var launchers: withPart("launcher").map(p => ({
        id: p.id, name: p.name, icon: p.icon ?? "extension",
        trigger: typeof p.launcher === "object" ? (p.launcher.trigger ?? "") : ""
    }))
    function query(text) {
        for (const l of launchers) {
            if (!l.trigger || !text.startsWith(l.trigger)) continue
            const prov = instances[l.id + ":launcher"]
            if (!prov || typeof prov.items !== "function") return []
            try {
                return (prov.items(text.slice(l.trigger.length).trim()) ?? [])
                    .map(it => Object.assign({ icon: l.icon, comment: l.name }, it, { _plugin: l.id }))
            } catch (e) { console.warn("Plugin", l.id, "items():", e); return [] }
        }
        return null      // no trigger matched: normal app search
    }
    function run(item) {
        const prov = instances[item._plugin + ":launcher"]
        try { prov?.run?.(item) } catch (e) { console.warn("Plugin", item._plugin, "run():", e) }
    }

    // ── manage: list / new / install / update / remove (scripts/plugin.py) ──
    function scan() { lister.running = true }
    function create(name, parts) { _do(["new", name, ...parts], "Created " + name) }
    function install(src) { _do(["install", src], "Installed") }
    function update(id) { _do(["update", id], "Updated " + id) }
    function remove(id) { setEnabled(id, false); _do(["remove", id], "Removed " + id) }
    function openFolder(id) { Quickshell.execDetached(["xdg-open", id ? dir + "/" + id : dir]) }
    function edit(id) { Quickshell.execDetached(["xdg-open", dir + "/" + id + "/plugin.json"]) }
    // Plugins' QML is read when it loads; reloading the shell picks up your edits.
    function reload() { Quickshell.reload(true) }

    function _do(args, ok) {
        if (busy) return
        busy = true
        message = ""
        runner.okText = ok
        runner.command = ["python3", tool, ...args]
        runner.running = true
    }
    Process {
        id: runner
        property string okText
        stdout: StdioCollector { id: rOut }
        stderr: StdioCollector { id: rErr }
        onExited: code => {
            root.busy = false
            root.messageIsError = code !== 0
            root.message = code === 0 ? okText : (rErr.text.trim().split("\n").pop() || "Failed")
            root.scan()
        }
    }
    Process {
        id: lister
        command: ["python3", root.tool, "list", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.all = JSON.parse(text).plugins ?? [] } catch (e) { console.warn("Plugins: bad list", e) }
                root.scanned = true
            }
        }
    }

    Timer { id: saveTimer; interval: 300; onTriggered: storeFile.writeAdapter() }
    FileView {
        id: storeFile
        path: Quickshell.statePath("plugins.json")
        blockLoading: true
        printErrors: false
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        adapter: JsonAdapter {
            id: store
            property var enabled: []
            property var settings: ({})
        }
    }

    Component.onCompleted: scan()
}

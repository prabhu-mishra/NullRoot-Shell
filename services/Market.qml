pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// The Marketplace (scripts/market.py): themes, wallpapers, plugins and widgets
// to add to the shell you have, instead of shipping them all with it.
// The list comes from Config.o.marketIndex (a GitHub repo's index.json).
Singleton {
    id: root
    readonly property string script: Quickshell.shellDir + "/scripts/market.py"

    property var items: []
    property bool loaded: false
    property bool loading: false
    property string error: ""
    property string note: ""             // "showing the last list" and the like
    property string busy: ""             // id being installed or removed
    property string message: ""          // the last thing that happened
    readonly property int updates: items.filter(i => i.update).length

    function refresh() {
        if (loading) return
        loading = true
        fetcher.command = ["python3", "-I", script, "fetch"].concat(Config.o.marketIndex ? [Config.o.marketIndex] : [])
        fetcher.running = true
    }
    function install(item) { run("install", item) }
    function remove(item) { run("remove", item) }
    function run(what, item) {
        if (busy) return
        busy = item.id
        message = (what === "install" ? (item.installed ? "Updating " : "Installing ") : "Removing ") + item.name + "…"
        doer.what = what
        doer.item = item
        doer.command = ["python3", "-I", script, what, item.id]
        doer.running = true
    }

    Process {
        id: fetcher
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false
                let d = null
                try { d = JSON.parse(text) } catch (e) {}
                if (!d) { root.error = "The marketplace didn't answer."; return }
                if (!d.ok) { root.error = d.error || "Something went wrong."; return }
                root.error = ""
                root.note = d.stale || ""
                root.items = d.items
                root.loaded = true
            }
        }
    }
    Process {
        id: doer
        property string what
        property var item
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null
                try { d = JSON.parse(text) } catch (e) {}
                const name = doer.item?.name ?? ""
                if (!d || !d.ok) root.message = (d?.error) || ("Couldn't " + doer.what + " " + name + ".")
                else {
                    const k = d.kind
                    root.message = doer.what === "install"
                        ? name + (k === "theme" ? " is in Appearance → Themes."
                                : k === "wallpaper" ? " is in your wallpapers."
                                : " is installed. Switch it on in Plugins.")
                        : name + " removed (it's in the Trash)."
                    if (k === "theme") Themes.loadUser()
                    if (k === "plugin" || k === "widget") Plugins.scan()
                }
                root.busy = ""
                lister.running = true            // installed / update marks
            }
        }
    }
    Process {
        id: lister
        command: ["python3", "-I", root.script, "list"]
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(text); if (d.ok && d.items.length) root.items = d.items } catch (e) {} } }
    }
}

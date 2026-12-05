pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Clipboard history through cliphist + wl-clipboard: everything you copy,
// text and images. Pinned text stays at the top (and survives "Clear all").
Singleton {
    id: root
    property bool available: false        // cliphist + wl-paste installed
    property var items: []                // [{ id, text, image, thumb }]
    readonly property string thumbs: Quickshell.env("HOME") + "/.cache/nullroot/clip"
    property bool watching: available && Config.o.clipHistory

    function refresh() { if (available && !lister.running) lister.running = true }
    function copy(item) {
        if (item.pinned && !item.id) Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | wl-copy', "sh", item.text])
        else Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", item.id + "\t"])
        Ui.close()
    }
    function remove(item) {
        if (item.pinned) unpin(item)
        if (item.id) Quickshell.execDetached(["sh", "-c", 'printf "%s\\t%s" "$1" "$2" | cliphist delete', "sh", item.id, item.raw ?? ""])
        items = items.filter(i => i !== item)
        later.restart()
    }
    function wipe() { Quickshell.execDetached(["cliphist", "wipe"]); items = []; later.restart() }

    // ── pins (text) ──
    property var pins: []
    function isPinned(text) { return pins.includes(text) }
    function pin(item) { if (!item.image && !isPinned(item.text)) { pins = [item.text].concat(pins); savePins() } }
    function unpin(item) { pins = pins.filter(p => p !== item.text); savePins() }
    function savePins() { pinFile.setText(JSON.stringify(pins)) }
    FileView {
        id: pinFile
        path: Quickshell.env("HOME") + "/.local/state/nullroot/clip-pins.json"
        printErrors: false
        onLoaded: { try { root.pins = JSON.parse(text()) } catch (e) { root.pins = [] } }
    }

    // everything to show: pins first, then history (no duplicates of pins)
    readonly property var shown: pins.map(p => ({ id: (items.find(i => i.text === p)?.id) ?? "", text: p, image: false, pinned: true }))
                                 .concat(items.filter(i => i.image || !isPinned(i.text)))

    Process {
        running: true
        command: ["sh", "-c", "command -v cliphist >/dev/null && command -v wl-paste >/dev/null && echo yes"]
        stdout: StdioCollector { onStreamFinished: { root.available = text.trim() === "yes"; root.refresh() } }
    }
    // keep recording what you copy
    Process {
        running: root.watching
        // stop a watcher left behind by an earlier shell first, so nothing is saved twice
        command: ["sh", "-c", 'pkill -u "$(id -u)" -f "^(/usr/bin/)?wl-paste --type text --watch cliphist"; exec wl-paste --type text --watch cliphist -max-items "$1" store', "sh", String(Config.o.clipMax)]
    }
    Process {
        running: root.watching
        // stop a watcher left behind by an earlier shell first, so nothing is saved twice
        command: ["sh", "-c", 'pkill -u "$(id -u)" -f "^(/usr/bin/)?wl-paste --type image --watch cliphist"; exec wl-paste --type image --watch cliphist -max-items "$1" store', "sh", String(Config.o.clipMax)]
    }
    Process {
        id: lister
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                const needThumbs = []
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t")
                    if (tab < 0) continue
                    const id = line.slice(0, tab), body = line.slice(tab + 1)
                    const img = body.match(/^\[\[ binary data .* (png|jpe?g|webp|bmp|gif) (\d+)x(\d+) \]\]$/)
                    if (img) {
                        const thumb = root.thumbs + "/" + id + "." + img[1]
                        out.push({ id: id, raw: body, text: img[2] + " × " + img[3] + " " + img[1].toUpperCase() + " image", image: true, thumb: "file://" + thumb })
                        if (needThumbs.length < 40) needThumbs.push(id + ":" + thumb)
                    } else out.push({ id: id, raw: body, text: body, image: false })
                }
                root.items = out
                if (needThumbs.length) {
                    thumbProc.command = ["sh", "-c", 'mkdir -p "$1"; shift; for x in "$@"; do id=${x%%:*}; f=${x#*:}; [ -s "$f" ] || printf "%s\\t" "$id" | cliphist decode > "$f"; done', "sh", root.thumbs].concat(needThumbs)
                    thumbProc.running = true
                }
            }
        }
    }
    Process { id: thumbProc; onExited: root.thumbsReady() }
    signal thumbsReady()
    Timer { id: later; interval: 300; onTriggered: root.refresh() }
    Connections { target: Ui; function onPanelChanged() { if (Ui.panel === "clipboard") root.refresh() } }
}

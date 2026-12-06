pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../config"

// Monitors: resolution and refresh rate, rotation, position, mirroring.
// Saved per screen in Config.o.screens { "eDP-1": { mode, x, y, transform, mirror } }
// and put back at start and after every Hyprland reload. Scale stays with
// Settings → Display → size (HyprOpts).
Singleton {
    id: root
    property var list: []          // from hyprctl monitors all -j
    readonly property var saved: Config.o.screens ?? ({})

    function refresh() { reader.running = true }
    function modes(m) {
        // "1920x1080@144.00Hz" → unique, biggest first
        const out = []
        for (const s of (m.availableModes ?? [])) {
            const r = s.match(/(\d+)x(\d+)@([\d.]+)/)
            if (!r) continue
            const v = { w: +r[1], h: +r[2], hz: Math.round(+r[3] * 100) / 100, id: `${r[1]}x${r[2]}@${(+r[3]).toFixed(2)}` }
            if (!out.some(o => o.id === v.id)) out.push(v)
        }
        return out.sort((a, b) => b.w * b.h - a.w * a.h || b.hz - a.hz)
    }
    function current(m) { return `${m.width}x${m.height}@${(+m.refreshRate).toFixed(2)}` }

    function change(name, patch) {
        const s = Object.assign({}, saved)
        s[name] = Object.assign({}, s[name] ?? {}, patch)
        Config.set("screens", s)
        apply(name)
    }
    function reset(name) {
        const s = Object.assign({}, saved); delete s[name]
        Config.set("screens", s)
        Quickshell.execDetached(["hyprctl", "reload"])
    }
    function lua(m) {
        const o = saved[m.name] ?? {}
        const mode = o.mode ?? current(m)
        const x = o.x ?? m.x, y = o.y ?? m.y
        const t = o.transform ?? m.transform ?? 0
        const parts = [`output = "${m.name}"`, `mode = "${mode}"`, `position = "${Math.round(x)}x${Math.round(y)}"`,
                       `scale = ${Math.round((m.scale ?? 1) * 1e6) / 1e6}`, `transform = ${t}`]
        if (o.mirror) parts.push(`mirror = "${o.mirror}"`)
        return `hl.monitor({ ${parts.join(", ")} })`
    }
    function apply(name) {
        const ms = name ? list.filter(m => m.name === name) : list.filter(m => saved[m.name])
        if (!ms.length) return
        Quickshell.execDetached(["hyprctl", "eval", ms.map(lua).join("\n")])
        later.restart()
    }

    Process {
        id: reader
        running: true
        command: ["hyprctl", "monitors", "all", "-j"]
        property bool first: true
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.list = JSON.parse(text) } catch (e) { return }
                if (reader.first) { reader.first = false; root.apply("") }
            }
        }
    }
    Timer { id: later; interval: 900; onTriggered: root.refresh() }
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (e.name === "configreloaded") again.restart()
            else if (e.name === "monitoraddedv2" || e.name === "monitorremovedv2") later.restart()
        }
    }
    Timer { id: again; interval: 1200; onTriggered: root.apply("") }
}

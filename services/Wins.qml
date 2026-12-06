pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Window helpers: minimize to a hidden workspace and bring back, maximize,
// tile, close. Minimized windows live on special:minimized; the bar lists them.
Singleton {
    id: root
    readonly property string hideWs: "special:minimized"
    readonly property var minimized: Hyprland.toplevels.values.filter(t => t.lastIpcObject?.workspace?.name === hideWs)
    readonly property var active: Hyprland.activeToplevel
    readonly property var activeIpc: active?.lastIpcObject ?? ({})
    readonly property bool activeFloating: !!activeIpc.floating && !activeIpc.fullscreen
        && !String(activeIpc.workspace?.name ?? "").startsWith("special")

    function addr(t) { const a = String(t?.address ?? ""); return a.startsWith("0x") ? a : "0x" + a }
    function sel(t) { return t ? `address:${addr(t)}` : "activewindow" }
    function d(lua) { Hyprland.dispatch(lua); later.restart() }

    function minimize(t) { d(`hl.dsp.window.move({ workspace = "${hideWs}", window = "${sel(t)}", follow = false })`) }
    function restore(t) {
        const ws = Hyprland.focusedWorkspace?.id ?? 1
        d(`hl.dsp.window.move({ workspace = ${ws}, window = "${sel(t)}" })`)
        d(`hl.dsp.focus({ window = "${sel(t)}" })`)
    }
    function restoreLast() { if (minimized.length) restore(minimized[minimized.length - 1]) }
    function maximize(t) { d(`hl.dsp.window.fullscreen({ mode = "maximized", window = "${sel(t)}" })`) }
    function tile(t) { d(`hl.dsp.window.float({ action = "disable", window = "${sel(t)}" })`) }
    function close(t) { d(`hl.dsp.window.close({ window = "${sel(t)}" })`) }

    // window geometry isn't sent as events: refresh while a floating window has focus
    function refresh() { Hyprland.refreshToplevels() }
    Timer { id: later; interval: 120; onTriggered: root.refresh() }
    Timer {
        interval: 90; repeat: true
        running: root.activeFloating
        onTriggered: root.refresh()
    }
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (["activewindowv2", "changefloatingmode", "movewindowv2", "openwindow", "closewindow", "fullscreen", "windowtitlev2"].includes(e.name))
                later.restart()
        }
    }
}

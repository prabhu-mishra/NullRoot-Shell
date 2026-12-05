pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Momo's timers: countdown, stopwatch and focus (Pomodoro). Survives a
// restart: running timers are stored as wall-clock deadlines.
Singleton {
    id: root
    // mode: "" | countdown | stopwatch | focus
    readonly property string mode: st.mode
    readonly property bool running: st.mode !== "" && st.runningSince > 0
    readonly property bool paused: st.mode !== "" && st.runningSince === 0
    readonly property string phase: st.phase              // focus | short | long (focus mode)
    readonly property int round: st.round                 // finished focus sessions
    property real now: Date.now()
    Timer { interval: 250; repeat: true; running: root.mode !== ""; onTriggered: { root.now = Date.now(); root.check() } }

    // milliseconds left (countdown/focus) or elapsed (stopwatch)
    readonly property real value: {
        if (!st.mode) return 0
        const spent = st.spent + (st.runningSince ? now - st.runningSince : 0)
        return st.mode === "stopwatch" ? spent : Math.max(0, st.total - spent)
    }
    readonly property real total: st.total
    readonly property real progress: st.mode === "stopwatch" || !st.total ? 0 : 1 - value / st.total
    readonly property string label: !st.mode ? "" : st.mode === "stopwatch" ? "Stopwatch"
                                  : st.mode === "focus" ? (st.phase === "focus" ? "Focus" : st.phase === "long" ? "Long break" : "Break") : "Timer"
    function clock(ms) {
        const s = Math.round(ms / 1000), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60)
        return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s % 60).padStart(2, "0")
    }
    readonly property string text: clock(value)

    signal finished(string mode, string phase)

    // ── control ──
    function begin(mode, ms, phase) {
        st.mode = mode; st.total = ms; st.spent = 0; st.runningSince = Date.now(); st.phase = phase ?? ""
        now = Date.now(); save()
    }
    function countdown(minutes) { begin("countdown", Math.max(1, minutes) * 60000) }
    function stopwatch() { begin("stopwatch", 0) }
    function focus(minutes) { st.round = 0; begin("focus", (minutes || st.focusMin) * 60000, "focus") }
    function pause() { if (running) { st.spent += Date.now() - st.runningSince; st.runningSince = 0; save() } }
    function resume() { if (paused) { st.runningSince = Date.now(); save() } }
    function toggle() { running ? pause() : resume() }
    function stop() { st.mode = ""; st.spent = 0; st.runningSince = 0; st.phase = ""; save() }
    function skip() { if (st.mode === "focus") next() }
    function addMinutes(m) { if (st.mode === "countdown" || st.mode === "focus") { st.total += m * 60000; save() } }

    function next() {
        const was = st.phase
        if (was === "focus") {
            st.round += 1
            const long = st.round % st.longEvery === 0
            begin("focus", (long ? st.longMin : st.shortMin) * 60000, long ? "long" : "short")
        } else begin("focus", st.focusMin * 60000, "focus")
    }
    function check() {
        if (!running || st.mode === "stopwatch" || value > 0) return
        const m = st.mode, p = st.phase
        if (m === "focus") next(); else stop()
        finished(m, p)
    }
    function setFocusMinutes(f, s, l) { st.focusMin = f; st.shortMin = s; st.longMin = l; save() }
    readonly property int focusMin: st.focusMin

    function save() { saveTimer.restart() }
    Timer { id: saveTimer; interval: 200; onTriggered: file.writeAdapter() }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/nullroot/momo/timer.json"
        blockLoading: true
        printErrors: false
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        adapter: JsonAdapter {
            id: st
            property string mode: ""
            property real total: 0
            property real spent: 0
            property real runningSince: 0
            property string phase: ""
            property int round: 0
            property int focusMin: 25
            property int shortMin: 5
            property int longMin: 15
            property int longEvery: 4
        }
    }
}

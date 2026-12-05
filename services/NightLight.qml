pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../config"

// Night light: a warm screen through a tiny Hyprland screen shader that we
// write ourselves (no extra programs). On by hand, on a schedule, or from
// sunset to sunrise (needs a weather place). Fades in and out.
Singleton {
    id: root
    property bool snoozed: false            // turned off by hand during the scheduled time
    property bool scheduled: false
    readonly property bool active: Config.o.nightLight || (scheduled && !snoozed)
    readonly property int target: active ? Math.max(1500, Math.min(6400, Config.o.nightTemp)) : 6500

    function toggle() {
        if (active) { Config.set("nightLight", false); if (scheduled) snoozed = true }
        else { snoozed = false; Config.set("nightLight", true) }
    }

    // ── schedule ──
    function minutes(hhmm) { const p = String(hhmm).split(":"); return (+p[0] || 0) * 60 + (+p[1] || 0) }
    function check() {
        const d = new Date(), m = d.getHours() * 60 + d.getMinutes()
        let on = false
        if (Config.o.nightSchedule === "custom") {
            const a = minutes(Config.o.nightFrom), b = minutes(Config.o.nightTo)
            on = a <= b ? (m >= a && m < b) : (m >= a || m < b)
        } else if (Config.o.nightSchedule === "sun" && Weather.sunset > 0) {
            const t = d.getTime()
            on = t >= Weather.sunset || t < Weather.sunrise
        }
        if (on !== scheduled) { scheduled = on; snoozed = false }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.check() }
    Connections {
        target: Config.o
        function onNightScheduleChanged() { root.check() }
        function onNightFromChanged() { root.check() }
        function onNightToChanged() { root.check() }
    }

    // ── fade + apply ──
    property real shown: 6500
    Behavior on shown { NumberAnimation { duration: Theme.animate ? 1800 : 0; easing.type: Easing.InOutQuad } }
    onTargetChanged: shown = target
    Component.onCompleted: shown = target
    onShownChanged: if (!applyTimer.running) applyTimer.start()
    Timer { id: applyTimer; interval: 120; onTriggered: root.apply() }

    // colour temperature (K) → red/green/blue gains (blackbody approximation)
    function gains(k) {
        const t = k / 100
        const r = t <= 66 ? 1 : Math.min(1, 1.292936 * Math.pow(t - 60, -0.1332047592))
        const g = t <= 66 ? Math.min(1, Math.max(0, 0.390081579 * Math.log(t) - 0.631841444)) : Math.min(1, 1.129890861 * Math.pow(t - 60, -0.0755148492))
        const b = t >= 66 ? 1 : t <= 19 ? 0 : Math.min(1, Math.max(0, 0.543206789 * Math.log(t - 10) - 1.196254089))
        return [r, g, b]
    }
    readonly property string dir: Quickshell.env("HOME") + "/.local/state/nullroot"
    property bool applied: false
    function apply() {
        const k = Math.round(shown / 50) * 50
        if (k >= 6450) {
            if (applied) Quickshell.execDetached(["hyprctl", "eval", 'hl.config({ decoration = { screen_shader = "" } })'])
            applied = false
            return
        }
        const g = gains(k).map(v => v.toFixed(4))
        const path = dir + "/night-" + k + ".frag"
        const src = "#version 300 es\nprecision highp float;\nin vec2 v_texcoord;\nuniform sampler2D tex;\nout vec4 fragColor;\n"
                  + "void main() {\n    vec4 c = texture(tex, v_texcoord);\n    fragColor = vec4(c.r * " + g[0] + ", c.g * " + g[1] + ", c.b * " + g[2] + ", c.a);\n}\n"
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && [ -f "$2" ] || printf "%s" "$3" > "$2"; hyprctl eval "hl.config({ decoration = { screen_shader = \\"$2\\" } })" >/dev/null',
                                 "sh", dir, path, src])
        applied = true
    }
    // a Hyprland config reload resets the shader: put it back
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "configreloaded" && root.applied) { root.applied = true; reapply.restart() } }
    }
    Timer { id: reapply; interval: 400; onTriggered: root.apply() }
}

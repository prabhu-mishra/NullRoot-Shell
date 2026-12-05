pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Desktop settings Momo can change: "/set gaps-in 8", "bar ko bottom pe kar do".
// Each: { id, title, kind: "config" | "hypr", key, type: bool | int | float | choice | str,
//         options, min, max, pct (0–1 values shown as %) }
Singleton {
    id: root
    readonly property var list: [
        // look
        { id: "dark",            title: "Dark mode",                kind: "config", key: "darkMode", type: "bool" },
        { id: "scheme",          title: "Colour style",             kind: "config", key: "scheme", type: "choice", prefix: "scheme-",
          options: ["tonal-spot", "vibrant", "expressive", "fruit-salad", "rainbow", "content", "fidelity", "neutral", "monochrome"] },
        { id: "font",            title: "Font",                     kind: "config", key: "fontFamily", type: "str" },
        { id: "rounding",        title: "Shell corner rounding",    kind: "config", key: "rounding", type: "float", min: 0, max: 1.5 },
        { id: "animations",      title: "Shell animations (off, fast, normal, relaxed)", kind: "config", key: "motion", type: "choice",
          options: ["off", "fast", "normal", "relaxed"], values: [0, 0.6, 1, 1.5] },
        { id: "panel-opacity",   title: "Panel opacity",            kind: "config", key: "panelOpacity", type: "float", min: 0.5, max: 1, pct: true },
        // bar
        { id: "bar-style",       title: "Bar style",                kind: "config", key: "barStyle", type: "choice", options: ["islands", "strip"] },
        { id: "bar-position",    title: "Bar position",             kind: "config", key: "barPosition", type: "choice", options: ["top", "bottom", "left", "right"] },
        { id: "workspaces",      title: "Workspaces in the bar",    kind: "config", key: "workspaceCount", type: "int", min: 1, max: 10 },
        { id: "bar-radius",      title: "Bar island radius",        kind: "config", key: "barRadius", type: "int", min: 0, max: 16 },
        { id: "bar-border",      title: "Animated bar border",      kind: "config", key: "barBorder", type: "bool" },
        { id: "bar-media",       title: "Now playing in the bar",   kind: "config", key: "barMedia", type: "bool" },
        { id: "bar-window",      title: "Window title in the bar",  kind: "config", key: "barActiveWindow", type: "bool" },
        { id: "bar-tray",        title: "Tray icons",               kind: "config", key: "barTray", type: "bool" },
        { id: "bar-phone",       title: "Phone battery in the bar", kind: "config", key: "barPhone", type: "bool" },
        { id: "clock-24h",       title: "24-hour clock",            kind: "config", key: "clock24h", type: "bool" },
        { id: "clock-seconds",   title: "Seconds on the clock",     kind: "config", key: "clockSeconds", type: "bool" },
        { id: "clock-date",      title: "Date on the clock",        kind: "config", key: "clockDate", type: "bool" },
        { id: "dynamic-island",  title: "Dynamic island",           kind: "config", key: "dynIsland", type: "bool" },
        // focus border
        { id: "border-style",    title: "Focus border animation",   kind: "config", key: "borderStyle", type: "choice", options: ["flow", "comet", "still", "solid"] },
        { id: "border-speed",    title: "Border seconds per turn",  kind: "config", key: "borderSpeed", type: "int", min: 2, max: 20 },
        { id: "focus-glow",      title: "Glow around focused window", kind: "config", key: "focusGlow", type: "bool" },
        // windows (Hyprland)
        { id: "gaps-in",         title: "Gaps between windows",     kind: "hypr", key: "general:gaps_in", type: "int", min: 0, max: 30 },
        { id: "gaps-out",        title: "Gaps at the screen edge",  kind: "hypr", key: "general:gaps_out", type: "int", min: 0, max: 60 },
        { id: "border-size",     title: "Window border width",      kind: "hypr", key: "general:border_size", type: "int", min: 0, max: 8 },
        { id: "window-rounding", title: "Window corner rounding",   kind: "hypr", key: "decoration:rounding", type: "int", min: 0, max: 30 },
        { id: "opacity",         title: "Focused window opacity",   kind: "hypr", key: "decoration:active_opacity", type: "float", min: 0.5, max: 1, pct: true },
        { id: "inactive-opacity", title: "Other windows opacity",   kind: "hypr", key: "decoration:inactive_opacity", type: "float", min: 0.5, max: 1, pct: true },
        { id: "dim",             title: "Dim unfocused windows",    kind: "hypr", key: "decoration:dim_inactive", type: "bool" },
        { id: "blur",            title: "Blur",                     kind: "hypr", key: "decoration:blur:enabled", type: "bool" },
        { id: "blur-size",       title: "Blur size",                kind: "hypr", key: "decoration:blur:size", type: "int", min: 1, max: 20 },
        { id: "blur-passes",     title: "Blur passes",              kind: "hypr", key: "decoration:blur:passes", type: "int", min: 1, max: 6 },
        { id: "shadows",         title: "Window shadows",           kind: "hypr", key: "decoration:shadow:enabled", type: "bool" },
        { id: "shadow-size",     title: "Shadow size",              kind: "hypr", key: "decoration:shadow:range", type: "int", min: 0, max: 40 },
        { id: "window-animations", title: "Window animations",      kind: "hypr", key: "animations:enabled", type: "bool" },
        { id: "layout",          title: "Tiling layout",            kind: "hypr", key: "general:layout", type: "choice", options: ["dwindle", "master"] },
        { id: "natural-scroll",  title: "Touchpad natural scroll",  kind: "hypr", key: "input:touchpad:natural_scroll", type: "bool" },
        { id: "tap-to-click",    title: "Touchpad tap to click",    kind: "hypr", key: "input:touchpad:tap_to_click", type: "bool" },
        { id: "mouse-speed",     title: "Mouse sensitivity (-1 to 1)", kind: "hypr", key: "input:sensitivity", type: "float", min: -1, max: 1 },
        // notifications, idle, night light
        { id: "popup-time",      title: "Notification popup seconds", kind: "config", key: "popupTimeout", type: "int", min: 2, max: 20 },
        { id: "popup-position",  title: "Notification popup side", kind: "config", key: "popupPosition", type: "choice", options: ["left", "center", "right"] },
        { id: "lock-after",      title: "Lock after (min, 0 = never)", kind: "config", key: "idleLock", type: "int", min: 0, max: 30 },
        { id: "screen-off",      title: "Screen off after (min)",   kind: "config", key: "idleScreenOff", type: "int", min: 0, max: 60 },
        { id: "sleep-after",     title: "Sleep after (min)",        kind: "config", key: "idleSuspend", type: "int", min: 0, max: 120 },
        { id: "night-temp",      title: "Night light warmth (K)",   kind: "config", key: "nightTemp", type: "int", min: 2500, max: 6000 },
        { id: "night-schedule",  title: "Night light schedule",     kind: "config", key: "nightSchedule", type: "choice", options: ["none", "custom", "sun"] },
        { id: "weather-unit",    title: "Weather unit",             kind: "config", key: "weatherUnit", type: "choice", options: ["c", "f"] },
        { id: "widgets",         title: "Desktop widgets",          kind: "config", key: "widgetsEnabled", type: "bool" },
        { id: "pip-mode",        title: "Picture in picture",       kind: "config", key: "pipMode", type: "choice", options: ["follow", "stay"] },
        { id: "pip-size",        title: "Picture in picture size", kind: "config", key: "pipSize", type: "choice", options: ["small", "medium", "large"] },
        { id: "pip-corner",      title: "Picture in picture corner", kind: "config", key: "pipCorner", type: "choice", options: ["br", "bl", "tr", "tl"] },
        { id: "clipboard",       title: "Clipboard history",        kind: "config", key: "clipHistory", type: "bool" },
        { id: "record-audio",    title: "Record audio with screen", kind: "config", key: "recordAudio", type: "bool" },
        // Momo
        { id: "momo",            title: "Show Momo",                kind: "config", key: "momoEnabled", type: "bool" },
        { id: "momo-corner",     title: "Momo's corner",            kind: "config", key: "momoCorner", type: "choice", options: ["bl", "br"] },
        { id: "momo-size",       title: "Momo's size",              kind: "config", key: "momoSize", type: "float", min: 0.6, max: 1.6, pct: true },
        { id: "momo-sounds",     title: "Momo's sounds",            kind: "config", key: "momoSounds", type: "bool" },
        { id: "momo-volume",     title: "Momo's sound volume",      kind: "config", key: "momoVolume", type: "float", min: 0, max: 1, pct: true },
        { id: "momo-breaks",     title: "Break nudges",             kind: "config", key: "momoBreaks", type: "bool" },
        { id: "momo-chatter",    title: "Momo's small talk",        kind: "config", key: "momoChatter", type: "bool" }
    ]

    function find(name) {
        const q = String(name ?? "").toLowerCase().trim().replace(/[\s_]+/g, "-")
        if (!q) return null
        return list.find(s => s.id === q || s.key.toLowerCase() === q)
            ?? list.find(s => s.id.startsWith(q))
            ?? list.find(s => s.title.toLowerCase().replace(/\s+/g, "-").includes(q))
            ?? null
    }
    // for spoken requests: exact names, or a few everyday words decided by the value
    function guess(name, value) {
        const q = String(name ?? "").toLowerCase().trim().replace(/[\s_]+/g, "-")
        const v = String(value ?? "").toLowerCase().trim()
        const exact = list.find(s => s.id === q || s.title.toLowerCase().replace(/\s+/g, "-") === q)
        if (exact) return exact
        const by = id => list.find(s => s.id === id)
        if (q === "bar") return by(/^(islands?|strip)$/.test(v) ? "bar-style" : "bar-position")
        if (q === "gaps" || q === "gap") return by("gaps-in")
        if (/^(window-)?(corners?|rounding|round)$/.test(q)) return by("window-rounding")
        if (q === "border" || q === "borders") return by(/^(flow|comet|still|solid)$/.test(v) ? "border-style" : "border-size")
        if (/^(transparency|window-opacity)$/.test(q)) return by("opacity")
        if (/^(animations?|animation)$/.test(q)) return by("window-animations")
        if (/^(shadow)$/.test(q)) return by("shadows")
        if (/^(clock)$/.test(q)) return by(/^(12|24)/.test(v) ? "clock-24h" : "clock-seconds")
        if (/^(seconds)$/.test(q)) return by("clock-seconds")
        if (/^(colou?r-?style|colours?|colors?)$/.test(q)) return by("scheme")
        if (/^(pip)$/.test(q)) return by(/^(small|medium|large)$/.test(v) ? "pip-size" : /^(br|bl|tr|tl)$/.test(v) ? "pip-corner" : "pip-mode")
        if (/^(notifications?|popups?)$/.test(q)) return by(/^(left|center|right)$/.test(v) ? "popup-position" : "popup-time")
        return null
    }
    function current(s) {
        const v = s.kind === "hypr" ? HyprOpts.value(s.key, undefined) : Config.o[s.key]
        return v
    }
    function show(s) {
        const v = current(s)
        if (v === undefined || v === null || v === "") return "—"
        if (s.type === "bool") return (v === true || v === 1 || v === "true") ? "on" : "off"
        if (s.type === "choice" && s.values) { const i = s.values.indexOf(Number(v)); return i >= 0 ? s.options[i] : String(v) }
        if (s.type === "choice" && s.prefix) return String(v).replace(s.prefix, "")
        if (s.pct) return Math.round(Number(v) * 100) + "%"
        return String(v)
    }
    function hint(s) {
        return s.type === "bool" ? "on | off" : s.type === "choice" ? s.options.join(" | ")
             : s.type === "str" ? "text" : s.min + "–" + s.max + (s.pct ? " (%)" : "")
    }

    // returns { ok, text }
    function set(name, raw) {
        const s = find(name)
        if (!s) return { ok: false, text: "“" + name + "” naam ki setting nahi mili. /set likh ke list dekh." }
        let r = String(raw ?? "").trim().toLowerCase()
        if (r === "") return { ok: false, text: s.title + " abhi: " + show(s) + "  ·  options: " + hint(s) }
        let v
        if (s.type === "bool") {
            if (/^(on|true|yes|haan|ha|1|chalu|enable)$/.test(r)) v = true
            else if (/^(off|false|no|nahi|na|0|band|disable)$/.test(r)) v = false
            else if (r === "toggle") v = !(show(s) === "on")
            else return { ok: false, text: s.title + ": on ya off bol." }
        } else if (s.type === "choice") {
            const i = s.options.findIndex(o => o === r || o.startsWith(r))
            if (i < 0) return { ok: false, text: s.title + " ke options: " + hint(s) }
            v = s.values ? s.values[i] : (s.prefix ?? "") + s.options[i]
        } else if (s.type === "str") {
            v = String(raw).trim()
        } else {
            let n = parseFloat(r)
            if (!Number.isFinite(n)) return { ok: false, text: s.title + " ke liye number chahiye (" + hint(s) + ")." }
            if (s.pct && (r.includes("%") || n > s.max)) n = n / 100
            if (s.type === "int") n = Math.round(n)
            if (n < s.min || n > s.max) return { ok: false, text: s.title + " " + s.min + " se " + s.max + " ke beech hona chahiye." }
            v = n
        }
        if (s.kind === "hypr") HyprOpts.set(s.key, v)
        else if (s.key === "barStyle") Settings.setBarStyle(v)
        else Config.set(s.key, v)
        return { ok: true, text: s.title + " → " + (s.type === "bool" ? (v ? "on" : "off") : s.pct ? Math.round(v * 100) + "%" : s.values ? s.options[s.values.indexOf(v)] : String(v).replace(s.prefix ?? "", "")) + " ✅" }
    }
}

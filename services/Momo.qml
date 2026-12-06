pragma Singleton
import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower
import "../config"
import "../modules/companion/dialogue.js" as Lines

// Momo, your companion. She peeks from a screen corner, comes out when you
// call her (Super+M, a click) or when something actually matters, and hides
// in fullscreen apps and games.
Singleton {
    id: root
    readonly property bool enabled: Config.o.momoEnabled
    // why she's away right now ("" = she can be seen)
    readonly property string away: !enabled ? "off"
        : LockState.locked ? "locked"
        : (Hyprland.focusedWorkspace?.hasFullscreen ?? false) ? "fullscreen"
        : ""
    readonly property bool visible: enabled && away === ""

    // ── state ──
    property bool out: false               // fully out (speaking) vs peeking
    readonly property bool panelOpen: Ui.panel === "momo"
    property string mood: "idle"           // resting expression
    property string reaction: ""           // short-lived expression
    readonly property string expression: reaction || (sleepyHour ? "sleepy" : mood)
    readonly property bool sleepyHour: { const h = clock.date.getHours(); return h >= 1 && h < 5 }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    // speech bubble
    property string bubble: ""
    property int bubblePrio: 0
    Timer { id: bubbleTimer; onTriggered: { root.bubble = ""; root.bubblePrio = 0; if (!root.panelOpen) root.out = false } }
    Timer { id: reactTimer; onTriggered: root.reaction = "" }

    // say something. prio: 0 chatter · 1 useful · 2 important (shows over DND)
    function say(text, expression, ms, prio) {
        prio = prio ?? 1
        if (!text) return
        if (bubble && prio < bubblePrio) return
        if (prio < 2 && Notifs.dnd && !panelOpen) return
        bubble = text
        bubblePrio = prio
        if (expression) react(expression, Math.max(2500, ms ?? 0))
        out = true
        bubbleTimer.interval = ms ?? Math.min(9000, 2500 + text.length * 60)
        bubbleTimer.restart()
    }
    function hush() { bubbleTimer.stop(); bubble = ""; bubblePrio = 0; out = false }
    function react(expression, ms) { reaction = expression; reactTimer.interval = ms ?? 1800; reactTimer.restart() }
    function line(category) { const l = Lines.linesFor(category); return l.length ? l[Math.floor(Math.random() * l.length)] : "" }

    // headpat: the more you pat her, the happier she is
    function pat() {
        react("affectionate", 2200)
        sound("headpat")
        st.affinity = (st.affinity ?? 0) + 1
        save()
        if (st.affinity % 10 === 0) say(["Hehe, " + st.affinity + " headpats! Tu best hai. ♡", "Itna pyaar? Main toh pighal gayi. 🥹"][Math.floor(Math.random() * 2)], "happy", 3500, 0)
    }
    readonly property int affinity: st.affinity ?? 0

    // ── sounds ──
    property var sfx: ({})
    function sound(name) {
        if (!Config.o.momoSounds) return
        let s = sfx[name]
        if (!s) {
            s = soundComp.createObject(root, { source: Qt.resolvedUrl("../modules/companion/assets/sounds/" + name + ".wav") })
            sfx[name] = s
        }
        s.volume = Config.o.momoVolume
        s.play()
    }
    Component { id: soundComp; SoundEffect {} }

    // ── greetings ──
    function greet() {
        const today = Qt.formatDate(new Date(), "yyyy-MM-dd")
        if (st.lastGreet === today) return
        st.lastGreet = today
        save()
        const h = new Date().getHours()
        const hello = h < 12 ? "Good morning!" : h < 17 ? "Hello hello!" : "Good evening!"
        const n = MomoTasks.todayList.length
        sound("welcome")
        say(hello + " " + (n ? "Aaj " + n + (n === 1 ? " kaam hai" : " kaam hain") + ", saath mein kar lenge. ✨" : root.line("dailyGreeting")), "happy", 6000, 1)
    }
    Timer { id: greetTimer; interval: 4000; onTriggered: root.greet() }
    Component.onCompleted: if (enabled) greetTimer.start()
    Connections { target: LockState; function onLockedChanged() { if (!LockState.locked && root.enabled) greetTimer.restart() } }

    // task done → cheer
    Connections {
        target: MomoTasks
        function onCompleted(task) {
            root.sound("task-complete")
            root.say(root.line("taskPraise"), "happy", 3500, 0)
            MomoMemory.add("Finished: " + task.title, "task")
        }
    }

    // ── speaking up on her own, only when it helps ──
    // alert(): bubble + dynamic island + a notification (so you see it even when she's hidden)
    signal alert(string icon, string title, string sub)
    property string panelTab: "chat"
    function openPanel(tab) { panelTab = tab ?? "chat"; Ui.open("momo") }
    // open her chat with text already typed (e.g. "/" for the command list)
    signal draft(string text)
    function type(text) { openPanel("chat"); draftLater.text = text; draftLater.restart() }
    Timer { id: draftLater; property string text: ""; interval: 120; onTriggered: root.draft(text) }
    function notify(title, body, urgent) {
        Quickshell.execDetached(["notify-send", "-a", "Momo", "-i", Qt.resolvedUrl("../modules/companion/assets/expressions/happy.png").toString().replace("file://", ""),
                                 "-u", urgent ? "critical" : "normal", title, body ?? ""])
    }
    function tell(text, expression, icon, title, sub, urgent) {
        say(text, expression, 7000, urgent ? 2 : 1)
        alert(icon, title, sub ?? "")
        if (away !== "" || Notifs.dnd) notify(title, sub, urgent)
    }

    // tasks
    Connections {
        target: MomoTasks
        enabled: Config.o.momoRemind
        function onDueSoon(t) { root.sound("pop"); root.tell("5 min mein: " + t.title + " ⏰", "curious", "schedule", t.title, "In 5 minutes") }
        function onDueNow(t) { root.sound("timer-complete"); root.tell("Time ho gaya! " + t.title + " 🔔", "pout", "notifications_active", t.title, "Now", true) }
    }
    // timers
    Connections {
        target: MomoTimer
        function onFinished(mode, phase) {
            root.sound("timer-complete")
            if (mode === "focus" && phase === "focus") {
                MomoMemory.add("Focus session done (" + MomoTimer.focusMin + " min)", "focus")
                root.tell(root.line("timerComplete"), "happy", "psychiatry", "Focus done", "Break time · " + MomoTimer.text, true)
            } else if (mode === "focus") root.tell("Break khatam, chalo wapas kaam pe! 💪", "curious", "psychiatry", "Back to focus", MomoTimer.text, true)
            else root.tell("Timer khatam! ⏰", "curious", "timer", "Timer done", "", true)
        }
    }
    // battery
    readonly property var battery: UPower.displayDevice
    readonly property int batteryPct: battery?.isLaptopBattery ? Math.round(battery.energyCapacity > 0 ? battery.energy / battery.energyCapacity * 100 : 100) : 100
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging || battery?.state === UPowerDeviceState.FullyCharged
    property int batteryWarned: 100
    onBatteryPctChanged: {
        if (charging) { batteryWarned = 100; return }
        if (!Config.o.momoBattery) return
        if (batteryPct <= 5 && batteryWarned > 5) { batteryWarned = 5; sound("pout"); tell("Battery " + batteryPct + "%! Abhi charger laga, warna main so jaungi. 😵", "pout", "battery_alert", "Battery " + batteryPct + "%", "Plug in now", true) }
        else if (batteryPct <= 15 && batteryWarned > 15) { batteryWarned = 15; tell("Battery " + batteryPct + "% bachi hai. Charger dhoondh le? 🔌", "curious", "battery_low", "Battery " + batteryPct + "%", "Plug in soon") }
    }
    onChargingChanged: if (charging) batteryWarned = 100

    // phone / tablet (KDE Connect) coming and going
    Connections {
        target: Phones
        function onArrived(d) { root.say(d.name + " aa gaya! 👋" + (d.battery >= 0 ? " Battery " + d.battery + "%." : ""), "happy", 4000, 0) }
        function onLeft(d) { root.say(d.name + " disconnect ho gaya.", "idle", 3000, 0) }
    }
    // phone / tablet battery (KDE Connect)
    property var phoneWarned: ({})
    Connections {
        target: Phones
        enabled: Config.o.momoPhone
        function onDevicesChanged() {
            const w = Object.assign({}, root.phoneWarned)
            for (const d of Phones.connected) {
                if (d.charging || d.battery > 15) { delete w[d.id]; continue }
                if (d.battery >= 0 && !w[d.id]) {
                    w[d.id] = true
                    root.tell(d.name + " ki battery " + d.battery + "% hai, charge pe laga de! 🔌", "curious", Phones.icon(d), d.name + " " + d.battery + "%", "Plug it in")
                }
            }
            root.phoneWarned = w
        }
    }

    // heat
    property real lastHeat: 0
    Process {
        id: heat
        command: ["sh", "-c", "cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const c = Math.round(Number(text.trim()) / 1000)
                if (c >= 90 && Date.now() - root.lastHeat > 30 * 60000) {
                    root.lastHeat = Date.now()
                    root.tell("PC " + c + "°C pe hai! 🔥 Thoda saans lene de, ya fan check kar.", "pout", "device_thermostat", c + "°C", "Running hot")
                }
            }
        }
    }
    Timer { interval: 60000; repeat: true; running: Config.o.momoHeat && root.enabled; onTriggered: heat.running = true }

    // breaks: after a long stretch of use with no real pause
    IdleMonitor { id: idle5; timeout: 300; respectInhibitors: false }
    property real activeSince: Date.now()
    Connections { target: idle5; function onIsIdleChanged() { if (!idle5.isIdle) root.activeSince = Date.now() } }
    Timer {
        interval: 60000; repeat: true; running: Config.o.momoBreaks && root.enabled
        onTriggered: {
            if (idle5.isIdle || root.away === "fullscreen" || (MomoTimer.mode === "focus" && MomoTimer.phase === "focus")) return
            if (Date.now() - root.activeSince >= Config.o.momoBreakMin * 60000) {
                root.activeSince = Date.now()
                const mins = Config.o.momoBreakMin
                root.say([mins + " min se lagatar laga hai. Paani pi, aankhein aaram de, 2 min stretch! 🌸",
                          "Break time! Uth, thoda ghoom aa. Main yahin hoon. 🥤",
                          "Bhai " + mins + " min ho gaye. Screen se nazar hata 20 sec ke liye, door dekh. 👀"][Math.floor(Math.random() * 3)], "curious", 9000, 1)
            }
        }
    }

    // updates (once a day)
    Connections {
        target: Updates
        enabled: Config.o.momoUpdates
        function onCountChanged() {
            const today = Qt.formatDate(new Date(), "yyyy-MM-dd")
            if (Updates.count > 0 && st.lastUpdateNote !== today) {
                st.lastUpdateNote = today; root.save()
                root.say(Updates.count + " updates aaye hain" + (Updates.shellUpdate ? " (Quickshell bhi!)" : "") + ". Bolo toh \"updates install karo\". 📦", "curious", 7000, 1)
            }
        }
    }

    // a bit of chatter now and then (off by default)
    Timer {
        interval: 45 * 60000; repeat: true; running: Config.o.momoChatter && root.visible
        onTriggered: if (!root.bubble && !root.panelOpen) root.say(root.line("ambient"), "idle", 6000, 0)
    }

    // a little memory of what she knows about you
    function save() { saveTimer.restart() }
    Timer { id: saveTimer; interval: 400; onTriggered: file.writeAdapter() }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/nullroot/momo/state.json"
        blockLoading: true
        printErrors: false
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        adapter: JsonAdapter {
            id: st
            property int affinity: 0
            property string lastGreet: ""
            property string lastUpdateNote: ""
        }
    }
}

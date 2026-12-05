pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Momo's optional AI (scripts/momo_brain.py). Only text the offline brain
// couldn't place comes here. The model may call Momo's tools; anything that
// needs a "pakka?" still asks first.
Singleton {
    id: root
    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../scripts/momo_brain.py").toString().replace(/^file:\/\//, ""))
    readonly property string provider: Config.o.momoAi
    property bool hasKey: false
    readonly property bool local: provider === "openai" && /localhost|127\.0\.0\.1/.test(Config.o.momoAiBase)
    readonly property bool ready: provider !== "off" && (hasKey || local)
    onProviderChanged: checkKey()
    Component.onCompleted: checkKey()

    function checkKey() {
        if (provider === "off") { hasKey = false; return }
        keyCheck.command = ["python3", script, "haskey", provider]
        keyCheck.running = true
    }
    Process { id: keyCheck; stdout: StdioCollector { onStreamFinished: root.hasKey = text.trim() === "yes" } }

    // store a key; it goes in through the environment, never on a command line
    signal keySaved()
    function setKey(key) {
        keySet.environment = { NR_KEY: key }
        keySet.command = ["python3", script, "setkey", provider]
        keySet.running = true
    }
    Process { id: keySet; onExited: { root.checkKey(); root.keySaved() } }

    function context() {
        const b = Momo.batteryPct
        return {
            time: Qt.formatDateTime(new Date(), "dddd yyyy-MM-dd HH:mm"),
            tasks_today: MomoTasks.todayList.map(t => t.title + (t.due.length > 10 ? " @" + t.due.slice(11) : "")),
            upcoming: MomoTasks.upcoming.slice(0, 5).map(t => t.title + " @" + t.due),
            timer: MomoTimer.mode ? MomoTimer.label + " " + MomoTimer.text : "none",
            battery: b < 100 || Momo.battery?.isLaptopBattery ? b + "%" : "n/a",
            devices: Phones.connected.map(d => d.name + " (" + d.type + (d.battery >= 0 ? ", " + d.battery + "%" : "") + ")"),
            playing: MomoTools.player ? (MomoTools.player.trackTitle || "") : ""
        }
    }

    function ask(text) {
        if (proc.running) proc.running = false
        proc.payload = JSON.stringify({ provider: provider, model: Config.o.momoAiModel, base: Config.o.momoAiBase,
                                        messages: MomoBrain.chat, tools: MomoTools.schema, context: context() })
        proc.running = true
    }
    Process {
        id: proc
        property string payload: ""
        command: ["python3", root.script, "ask"]
        stdinEnabled: true
        onStarted: { write(payload); stdinEnabled = false }
        onRunningChanged: if (!running) stdinEnabled = true
        stdout: StdioCollector {
            onStreamFinished: {
                let r
                try { r = JSON.parse(text) } catch (e) { r = { error: "no answer" } }
                root.handle(r)
            }
        }
    }
    function handle(r) {
        if (r.error) {
            MomoBrain.reply(r.error === "nokey" ? "AI ki key nahi mili. Settings → Companion mein daal de. 🔑"
                                                 : "AI se baat nahi ho paayi 😵 (" + r.error.slice(0, 120) + ")", "pout")
            return
        }
        const calls = (r.calls ?? []).filter(c => MomoTools.find(c.name))
        if (!calls.length) { MomoBrain.reply(r.say || "Hmm… 🤔"); return }
        if (r.say) MomoBrain.post("momo", r.say)
        // run them one by one; a call needing confirmation stops and asks
        const results = []
        const step = i => {
            if (i >= calls.length) { MomoBrain.reply(results.join("\n")); return }
            const c = calls[i]
            if (MomoTools.needsConfirm(c.name, c.args)) {
                if (results.length) MomoBrain.post("momo", results.join("\n"))
                MomoBrain.use(c.name, c.args)
                return
            }
            MomoTools.run(c.name, c.args, t => { results.push(t); step(i + 1) })
        }
        step(0)
    }
}

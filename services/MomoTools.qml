pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "../config"

// What Momo can do. Each tool: { name, desc, params, confirm, run(args, done) }.
// done(text) reports back what happened (in Momo's words). The offline brain
// and the optional AI both call tools through run(name, args, done).
// No tool runs arbitrary shell commands.
Singleton {
    id: root
    readonly property PwNode sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [root.sink] }
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    function pct(v) { return Math.round(v * 100) + "%" }
    function onOff(v) { return v ? "on" : "off" }
    function bool(v, cur) { return v === undefined || v === null || v === "" || v === "toggle" ? !cur : (v === true || v === "on" || v === "true") }

    readonly property var list: [
        { name: "set_volume", desc: "Set or change the speaker volume, or mute/unmute.",
          params: { percent: "number 0-100 (absolute)", change: "number, e.g. 10 or -10 (relative)", mute: "true | false | toggle" },
          run: (a, done) => {
              if (!sink?.audio) return done("Koi speaker hi nahi mila. 🥲")
              if (a.mute !== undefined) { sink.audio.muted = root.bool(a.mute, sink.audio.muted); return done(sink.audio.muted ? "Mute kar diya. 🤫" : "Awaaz wapas on. 🔊") }
              const v = a.percent !== undefined ? a.percent / 100 : sink.audio.volume + (a.change ?? 10) / 100
              Audio.setVolume(sink, v)
              done("Volume " + root.pct(sink.audio.volume) + ".")
          } },
        { name: "set_brightness", desc: "Set or change screen brightness.",
          params: { percent: "number 0-100", change: "number, relative" },
          run: (a, done) => {
              const v = a.percent !== undefined ? a.percent / 100 : Brightness.value + (a.change ?? 10) / 100
              Brightness.set(Math.max(0.01, Math.min(1, v)))
              done("Brightness " + root.pct(Math.max(0.01, Math.min(1, v))) + ".")
          } },
        { name: "night_light", desc: "Turn night light (warm screen) on or off.", params: { on: "true | false | toggle" },
          run: (a, done) => { const want = root.bool(a.on, NightLight.active); if (want !== NightLight.active) NightLight.toggle(); done("Night light " + root.onOff(want) + ". 🌙") } },
        { name: "caffeine", desc: "Keep the screen awake (no lock/sleep) on or off.", params: { on: "true | false | toggle" },
          run: (a, done) => { const want = root.bool(a.on, Idle.caffeine); if (want !== Idle.caffeine) Idle.toggleCaffeine(); done(want ? "Caffeine on: screen jaagta rahega. ☕" : "Caffeine off.") } },
        { name: "do_not_disturb", desc: "Silence notifications on or off.", params: { on: "true | false | toggle" },
          run: (a, done) => { const want = root.bool(a.on, Notifs.dnd); Notifs.setDnd(want); done(want ? "Do not disturb on. Shhh. 🤫" : "Notifications wapas on.") } },
        { name: "dark_mode", desc: "Dark or light colours.", params: { on: "true | false | toggle" },
          run: (a, done) => { const want = root.bool(a.on, Config.o.darkMode); Config.set("darkMode", want); done(want ? "Dark mode. 🌚" : "Light mode. ☀️") } },
        { name: "theme", desc: "Apply a theme preset, or 'reset' for colours from your own wallpaper. Themes: battleground, tactical, fortress, clay, cyber, developer.",
          params: { name: "theme id or reset" },
          run: (a, done) => {
              const n = String(a.name ?? "").toLowerCase()
              if (/reset|default|apna|own|original/.test(n)) { Themes.reset(); return done("Tera apna look wapas laga diya.") }
              const t = Themes.list.find(x => x.id === n || x.name.toLowerCase() === n || n.includes(x.id))
              if (!t) return done("Ye theme nahi mili. Hai: " + Themes.list.map(x => x.name).join(", ") + ".")
              Themes.apply(t.id); done(t.name + " theme laga di! ✨")
          } },
        { name: "screenshot", desc: "Take a screenshot.", params: { mode: "region | window | screen" },
          run: (a, done) => { Capture.shot(["region", "window", "screen"].includes(a.mode) ? a.mode : "region", false); done("Screenshot le rahi hoon. 📸") } },
        { name: "record_screen", desc: "Start or stop screen recording.", params: { action: "start | stop" },
          run: (a, done) => {
              if (a.action === "stop" || (a.action !== "start" && Capture.recording)) { Capture.stop(); return done("Recording band.") }
              Capture.record(a.mode === "screen" ? "screen" : "region"); done("Area chun, recording shuru karti hoon. 🔴")
          } },
        { name: "open_app", desc: "Open an installed app by name.", params: { name: "app name" },
          run: (a, done) => {
              const e = Apps.query(String(a.name ?? ""))[0]
              if (!e || !a.name) return done("“" + (a.name ?? "") + "” naam ka app nahi mila. 🤔")
              Apps.launch(e); done(e.name + " khol diya.")
          } },
        { name: "open_panel", desc: "Open part of the shell.", params: { name: "clipboard | overview | wallpaper | settings | controlcenter | launcher | capture | mixer | speedtest" },
          run: (a, done) => {
              const n = String(a.name ?? "")
              if (n === "settings") Ui.openSettings("")
              else if (n === "mixer") { Ui.ccPage = "sound"; Ui.open("cc") }
              else if (n === "speedtest") { Ui.ccPage = "speedtest"; Ui.open("cc") }
              else Ui.open(n === "controlcenter" ? "cc" : n)
              done("Le, khol diya.")
          } },
        { name: "calculate", desc: "Maths, unit conversion (10 km to mi) or currency (100 usd to inr).", params: { expression: "what to work out" },
          run: (a, done) => {
              const r = Extras.query(String(a.expression ?? ""))
              if (!r || !r.length) return done("Ye calculate nahi ho paaya. 😅")
              done(r[0].name.replace(/^=\s*/, "") + (r[0].comment && !r[0].comment.includes("Enter") ? " (" + r[0].comment + ")" : ""))
          } },
        { name: "web_search", desc: "Search the web in the browser.", params: { query: "search text" },
          run: (a, done) => { Extras.web(String(a.query ?? "")).run(); done("Browser mein dhoondh rahi hoon: " + a.query) } },
        { name: "weather", desc: "Current weather and today's forecast.", params: {},
          run: (a, done) => {
              if (!Weather.hasPlace) return done("Pehle Settings → Display mein apna shehar set kar de, phir bataungi. 🌦️")
              if (!Weather.ready) { Weather.refresh(); return done("Mausam check kar rahi hoon, ek sec mein phir pooch.") }
              const n = Weather.now, d = Weather.days[0]
              done(Math.round(n.temp) + Weather.unit + ", " + Weather.words(n.code).toLowerCase() + " in " + Config.o.weatherPlace.split(",")[0]
                   + (d ? ". Aaj " + Math.round(d.min) + "–" + Math.round(d.max) + Weather.unit + (d.rain > 40 ? ", baarish ke chances " + d.rain + "% ☔" : "") : "") + ".")
          } },
        { name: "system_status", desc: "Battery, CPU, memory, temperature, uptime, pending updates.", params: {},
          run: (a, done) => {
              statusProc.done = done
              statusProc.running = true
          } },
        { name: "music", desc: "Control or ask about the music/video playing.", params: { action: "play | pause | toggle | next | previous | status" },
          run: (a, done) => {
              const p = root.player
              if (!p) return done("Abhi kuch chal hi nahi raha. 🎧")
              const act = a.action ?? "status"
              if (act === "play") p.play(); else if (act === "pause") p.pause(); else if (act === "toggle") p.togglePlaying()
              else if (act === "next") p.next(); else if (act === "previous") p.previous()
              done(act === "status" || act === "next" || act === "previous"
                   ? (act === "status" ? "Chal raha hai: " : "Agla: ") + (p.trackTitle || p.identity) + (p.trackArtist ? " · " + p.trackArtist : "")
                   : act === "pause" ? "Pause." : "Play. 🎶")
          } },
        { name: "add_task", desc: "Add a task or reminder. due is 'YYYY-MM-DD' or 'YYYY-MM-DD HH:MM' (24 h); a timed task reminds you.",
          params: { title: "what to do", due: "optional date/time", priority: "low | normal | high" },
          run: (a, done) => {
              const t = MomoTasks.add(a.title, a.due ?? "", a.priority ?? "normal")
              if (!t) return done("Kya yaad dilaun? Naam toh bata. 😅")
              done(t.due ? "Pakka! " + MomoTasks.dueText(t) + " ko yaad dilaungi: " + t.title + " ⏰" : "Task add: " + t.title + " ✅")
          } },
        { name: "list_tasks", desc: "List tasks.", params: { when: "today | upcoming | all | done" },
          run: (a, done) => {
              const w = a.when ?? "today"
              const l = w === "upcoming" ? MomoTasks.upcoming : w === "done" ? MomoTasks.history.slice(0, 8) : w === "all" ? MomoTasks.active : MomoTasks.todayList
              if (!l.length) return done(w === "today" ? "Aaj kuch pending nahi! Chill kar. 😌" : "Kuch nahi mila.")
              done(l.slice(0, 8).map(t => "• " + t.title + (t.due ? " (" + MomoTasks.dueText(t) + ")" : "")).join("\n") + (l.length > 8 ? "\n…aur " + (l.length - 8) : ""))
          } },
        { name: "complete_task", desc: "Mark a task done by (part of) its title.", params: { title: "task title" },
          run: (a, done) => { const t = MomoTasks.find(a.title ?? ""); if (!t) return done("Ye task list mein nahi mila."); MomoTasks.toggle(t.id); done("Done: " + t.title + " 🎉") } },
        { name: "remove_task", desc: "Delete a task by (part of) its title.", params: { title: "task title" },
          run: (a, done) => { const t = MomoTasks.find(a.title ?? "", true); if (!t) return done("Ye task nahi mila."); MomoTasks.remove(t.id); done("Hata diya: " + t.title) } },
        { name: "timer", desc: "Timers: a countdown in minutes, a focus (Pomodoro) session, a stopwatch, or pause/stop.",
          params: { action: "countdown | focus | stopwatch | pause | resume | stop | status", minutes: "number" },
          run: (a, done) => {
              const act = a.action ?? "countdown"
              if (act === "stop") { MomoTimer.stop(); return done("Timer band.") }
              if (act === "pause") { MomoTimer.pause(); return done("Pause kar diya.") }
              if (act === "resume") { MomoTimer.resume(); return done("Chalu.") }
              if (act === "status") return done(MomoTimer.mode ? MomoTimer.label + ": " + MomoTimer.text + (MomoTimer.paused ? " (paused)" : "") : "Koi timer nahi chal raha.")
              if (act === "stopwatch") { MomoTimer.stopwatch(); return done("Stopwatch shuru. ⏱️") }
              if (act === "focus") { MomoTimer.focus(a.minutes); return done((a.minutes || MomoTimer.focusMin) + " min focus! Phone side mein rakh, main time dekh rahi hoon. 💪") }
              const m = Number(a.minutes)
              if (!(m > 0)) return done("Kitne minute ka?")
              MomoTimer.countdown(m); done(m + " min ka timer laga diya. ⏳")
          } },
        { name: "journal", desc: "Save a note to your journal (Our Moments).", params: { text: "the note" },
          run: (a, done) => { MomoMemory.add(a.text); done("Journal mein likh liya. 📔") } },
        { name: "speed_test", desc: "Test the internet speed.", params: {},
          run: (a, done) => { SpeedTest.start(); Ui.ccPage = "speedtest"; Ui.open("cc"); done("Speed test chala diya, dekh. 🚀") } },
        { name: "updates", desc: "Check or install system updates.", params: { action: "check | install" }, confirm: a => a.action === "install",
          run: (a, done) => {
              if (a.action === "install") { Updates.update(); return done("Terminal mein update chalu kar diya.") }
              done(Updates.count ? Updates.count + " updates pending hain" + (Updates.shellUpdate ? " (Quickshell bhi)" : "") + ". Bolo toh install karun?" : "Sab up to date hai. ✨")
          } },
        { name: "phone", desc: "The user's phone/tablet via KDE Connect: ring it (find it), its battery, send the clipboard, send a file, or browse its files.",
          params: { action: "ring | battery | send_clipboard | send_text | send_file | files | open_url | rename | list", device: "optional: phone | tablet | part of its name",
                    text: "for send_text: the text; for open_url: the link; for rename: the new name" },
          run: (a, done) => {
              if (!Phones.available) return done("Pehle KDE Connect install kar: Control centre → Phones. 📱")
              const list = Phones.connected
              if (!list.length) return done("Koi phone/tablet connected nahi hai. Same Wi-Fi pe hai na, aur KDE Connect app khuli hai? 🤔")
              const d = (a.device ? Phones.find(a.device) : null) ?? Phones.main
              const act = a.action ?? "battery"
              if (act === "battery") return done(list.map(x => x.name + ": " + (x.battery >= 0 ? x.battery + "%" + (x.charging ? " (charging)" : "") : "?")).join("\n"))
              if (act === "ring") { Phones.ring(d.id); return done(d.name + " baj raha hai! Sun ke dhoondh. 🔔") }
              if (act === "send_clipboard") { Phones.sendClipboard(d.id); return done("Clipboard " + d.name + " pe bhej diya. 📲") }
              if (act === "send_file") { Phones.pickAndSend(d.id); return done("File chun, " + d.name + " pe bhej dungi.") }
              if (act === "files") { Phones.browse(d.id); return done(d.name + " ki files khol rahi hoon. 📂") }
              if (act === "send_text") { if (!a.text) return done("Kya bhejun?"); Phones.sendText(d.id, a.text); return done(d.name + " pe bhej diya: “" + a.text + "” 📲") }
              if (act === "open_url") { if (!a.text) return done("Kaunsa link?"); Phones.openUrl(d.id, a.text); return done(d.name + " pe khol diya: " + a.text + " 🌐") }
              if (act === "rename") { if (!a.text) return done("Naya naam kya rakhun?"); const old = d.name; Phones.rename(d.id, a.text); return done(old + " ab se “" + a.text + "” hai. ✨") }
              if (act === "list") return done(list.map(x => "• " + x.name + " (" + x.type + ")").join("\n"))
              done("Ye phone pe nahi kar sakti.")
          } },
        { name: "change_setting", desc: "Change a desktop setting (look, bar, clock, window gaps/borders/blur/shadows/opacity, animations, notifications, idle, night light, picture-in-picture, Momo). Use setting ids like gaps-in, bar-position, blur, window-rounding, clock-seconds; value like on/off, a number, or an option.",
          params: { setting: "setting id or name", value: "new value; empty = tell the current value" },
          run: (a, done) => done(MomoSettings.set(a.setting, a.value).text) },
        { name: "open_settings", desc: "Open NullRoot Settings, optionally on a page.", params: { page: "appearance | wallpaper | bar | controlcenter | widgets | notifications | display | battery | defaultapps | terminal | companion | plugins | windows | input | about" },
          run: (a, done) => { const p = MomoBrain.settingsPages.find(x => x.startsWith(String(a.page ?? "").toLowerCase()) && a.page) ?? "appearance"; Ui.openSettings(p); done("Settings khol di (" + p + ").") } },
        { name: "lock", desc: "Lock the screen.", params: {}, run: (a, done) => { done("Lock kar rahi hoon. Jaldi aana! 👋"); lockLater.start() } },
        { name: "power", desc: "Sleep, restart or power off the computer.", params: { action: "suspend | reboot | poweroff" }, confirm: a => true,
          run: (a, done) => {
              const act = ["suspend", "reboot", "poweroff"].includes(a.action) ? a.action : "suspend"
              done(act === "suspend" ? "Good night! 😴" : act === "reboot" ? "Restart kar rahi hoon…" : "Bye bye! 👋")
              powerProc.command = ["sh", "-c", "sleep 1.2; systemctl " + act]
              powerProc.running = true
          } }
    ]

    function find(name) { return list.find(t => t.name === name) ?? null }
    function needsConfirm(name, args) { const t = find(name); return !!(t && t.confirm && t.confirm(args ?? {})) }
    function run(name, args, done) {
        const t = find(name)
        if (!t) { done("Ye kaam mujhe nahi aata (" + name + ")."); return }
        try { t.run(args ?? {}, done) } catch (e) { console.warn("Momo tool", name, e); done("Oops, kuch gadbad ho gayi. 😵") }
    }
    // short catalogue for the AI
    readonly property var schema: list.map(t => ({ name: t.name, description: t.desc, params: t.params, confirm: !!t.confirm }))

    Timer { id: lockLater; interval: 900; onTriggered: LockState.lock() }
    Process { id: powerProc }
    Process {
        id: statusProc
        property var done: null
        command: ["sh", "-c", "s() { awk '/^cpu /{print $2+$3+$4+$5+$6+$7+$8+$9, $5+$6}' /proc/stat; }; set -- $(s); sleep 0.4; set -- $1 $2 $(s); "
                  + "t=$(($3-$1)); echo cpu $(( t>0 ? 100*(t-($4-$2))/t : 0 )); "
                  + "free -m | awk '/Mem:/{print \"mem\", $3, $2}'; "
                  + "for z in /sys/class/thermal/thermal_zone*/temp; do cat $z; done 2>/dev/null | sort -n | tail -1 | awk '{print \"temp\", int($1/1000)}'; "
                  + "echo up $(cut -d. -f1 /proc/uptime)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = {}
                for (const l of text.trim().split("\n")) { const p = l.split(" "); v[p[0]] = p.slice(1).map(Number) }
                const b = UPower.displayDevice
                const parts = []
                if (b?.isLaptopBattery) parts.push("Battery " + Math.round(b.energyCapacity > 0 ? b.energy / b.energyCapacity * 100 : 0) + "%" + (b.state === UPowerDeviceState.Charging ? " (charging)" : ""))
                if (v.cpu) parts.push("CPU " + v.cpu[0] + "%")
                if (v.mem) parts.push("RAM " + (v.mem[0] / 1024).toFixed(1) + "/" + (v.mem[1] / 1024).toFixed(1) + " GB")
                if (v.temp) parts.push(v.temp[0] + "°C")
                if (v.up) { const h = Math.floor(v.up[0] / 3600); parts.push("on for " + (h ? h + "h " : "") + Math.floor(v.up[0] % 3600 / 60) + "m") }
                if (Updates.count) parts.push(Updates.count + " updates")
                const hot = (v.temp?.[0] ?? 0) >= 85
                if (statusProc.done) statusProc.done(parts.join(" · ") + (hot ? "\nThoda garam hai, dhyaan rakh! 🔥" : ""))
            }
        }
    }
}

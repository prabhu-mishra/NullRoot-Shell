pragma Singleton
import QtQuick
import Quickshell
import "../config"

// Momo's offline brain: understands short Hinglish / English requests and
// turns them into tool calls (services/MomoTools.qml). Anything it can't
// place goes to the AI when one is set up (services/MomoAi.qml), otherwise
// she says what she can do.
Singleton {
    id: root
    // the conversation shown in her panel: [{ from: "me" | "momo", text, at }]
    property var chat: []
    property bool thinking: false
    property var pending: null             // a tool waiting for "haan"
    signal replied(string text)

    function post(from, text) { chat = chat.concat([{ from: from, text: text, at: Date.now() }]).slice(-80) }
    function reply(text, expression) {
        thinking = false
        post("momo", text)
        replied(text)
        Momo.say(text, expression ?? "happy", Math.min(9000, 2500 + text.length * 55), 2)
    }
    function clear() { chat = []; pending = null }

    // ── entry point ──
    function ask(text) {
        text = String(text ?? "").trim()
        if (!text) return
        post("me", text)
        const t = text.toLowerCase().replace(/[?!.]+$/, "")

        // answering "pakka?"
        if (pending) {
            const p = pending
            pending = null
            if (/^(haan|ha|han|yes|y|ok|okay|kar do|kardo|karo|sure|pakka|ji|yep|chalo)\b/.test(t)) return use(p.tool, p.args)
            if (/^(nahi|na|no|nope|mat|cancel|rehne do|ruk)\b/.test(t)) return reply("Theek hai, cancel. 👍", "idle")
        }
        const hit = understand(t, text)
        if (hit) {
            if (hit.say) return reply(hit.say, hit.expression)
            return use(hit.tool, hit.args)
        }
        if (MomoAi.ready) { thinking = true; MomoAi.ask(text); return }
        reply("Hmm, ye samajh nahi aaya. 🥲 Main ye kar sakti hoon: reminders (\"5 baje mummy ko call yaad dilana\"), timers (\"25 min focus\"), "
              + "volume/brightness, night light, theme, screenshot, apps kholna, weather, system status, music, calculator. "
              + "Settings → Companion mein AI jodoge toh normal baat bhi kar lungi!", "curious")
    }
    function use(tool, args) {
        if (MomoTools.needsConfirm(tool, args)) {
            pending = { tool: tool, args: args }
            const what = tool === "power" ? ({ suspend: "PC sula dun", reboot: "restart kar dun", poweroff: "PC band kar dun" }[args.action] ?? "ye karun")
                       : tool === "updates" ? "updates install karun" : "ye karun"
            return reply("Pakka " + what + "? (haan / nahi)", "curious")
        }
        thinking = true
        MomoTools.run(tool, args, text => root.reply(text, "happy"))
    }

    // ── time words → "YYYY-MM-DD[ HH:MM]" ──
    function pad(n) { return String(n).padStart(2, "0") }
    function parseWhen(t) {
        const now = new Date()
        let day = null, hour = null, min = 0, used = []
        const take = re => { const m = t.match(re); if (m) used.push(m[0]); return m }
        // relative: in 10 min · 10 min baad/me · 2 ghante baad · half an hour
        let m = take(/\b(?:in\s+)?(\d+|ek|do|teen|aadha|half an?)\s*(sec|second|seconds|min|mins|minute|minutes|minat|ghanta|ghante|ghanto|hour|hours|hr|hrs)\b(?:\s*(?:baad|bad|me|mein|later))?/)
        if (m) {
            const num = { ek: 1, do: 2, teen: 3, aadha: 0.5, "half a": 0.5, "half an": 0.5 }[m[1]] ?? Number(m[1])
            const unitMs = /sec/.test(m[2]) ? 1000 : /min/.test(m[2]) ? 60000 : 3600000
            const d = new Date(now.getTime() + num * unitMs)
            return { due: stamp(d, true), rest: strip(t, used), minutes: num * unitMs / 60000 }
        }
        // day words
        if (take(/\b(parso|day after tomorrow)\b/)) day = 2
        else if (take(/\b(kal|tomorrow|tmrw)\b/)) day = 1
        else if (take(/\b(aaj|today|tonight)\b/)) day = 0
        const wd = ["sunday|ravivar|itwar", "monday|somvar", "tuesday|mangalvar", "wednesday|budhvar", "thursday|guruvar", "friday|shukravar", "saturday|shanivar"]
        for (let i = 0; i < 7 && day === null; i++) {
            if (take(new RegExp("\\b(?:on\\s+|next\\s+|agle\\s+)?(" + wd[i] + ")\\b"))) day = (i - now.getDay() + 7) % 7 || 7
        }
        // part of day
        let part = ""
        const pm = take(/\b(subah|morning|dopahar|afternoon|shaam|sham|evening|raat|night|tonight)\b(?:\s*(?:ko|mein|me))?/)
        if (pm) part = /subah|morning/.test(pm[1]) ? "am" : /dopahar|afternoon/.test(pm[1]) ? "noon" : "pm"
        // clock time: 5 baje · 5:30 · 5.30 · 5pm · at 17:00 · saade 5
        m = take(/\b(?:at\s+|@\s*)?(saade|sava|paune)?\s*(\d{1,2})(?:[:.](\d{2}))?\s*(am|pm|baje|bje|o'?clock|hrs)?\b(?:\s*(?:ko|tak|pe))?/)
        if (m && (m[4] || m[3] || m[1] || /\bat\s|@/.test(m[0]) || part)) {
            hour = Number(m[2]); min = Number(m[3] ?? 0)
            if (m[1] === "saade") min = 30
            else if (m[1] === "sava") min = 15
            else if (m[1] === "paune") { hour -= 1; min = 45 }
            const ap = m[4]
            if (ap === "pm" && hour < 12) hour += 12
            else if (ap === "am" && hour === 12) hour = 0
            else if (!ap || ap === "baje" || ap === "bje" || /o'?clock|hrs/.test(ap)) {
                if (part === "pm" && hour < 12) hour += 12
                else if (part === "noon" && hour < 6) hour += 12
                else if (!part && hour >= 1 && hour <= 7 && !m[3]) hour += 12      // "5 baje" usually means 5 pm
            }
            if (hour > 23 || min > 59) { hour = null; min = 0 }
        } else if (m) used.pop()
        if (hour === null && part) hour = part === "am" ? 9 : part === "noon" ? 14 : 20
        if (day === null && hour === null) return null
        const d = new Date(now)
        d.setDate(d.getDate() + (day ?? 0))
        if (hour !== null) {
            d.setHours(hour, min, 0, 0)
            if (day === null && d < now) d.setDate(d.getDate() + 1)       // 9 baje, and it's already 10 → tomorrow
        }
        return { due: stamp(d, hour !== null), rest: strip(t, used) }
    }
    function stamp(d, time) { return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) + (time ? " " + pad(d.getHours()) + ":" + pad(d.getMinutes()) : "") }
    function strip(t, used) { for (const u of used) t = t.replace(u, " "); return t.replace(/\s+/g, " ").trim() }
    // remove the "remind me" words around a task title
    function cleanTitle(s) {
        // the asking words go anywhere; little joining words only at the ends
        s = s.replace(/\b(please|plz|pls|zara|mujhe|muje|mereko|mujhko|remind me( to| about)?|reminder( set)?( for| to)?|remind|yaad (dila|dilana|dilaana|dila dena|dilaiyo|kara|karwa|karana|rakhna)|yaad|set|add( a)?( task)?|todo|to do|task)\b/g, " ")
        s = s.replace(/\s+/g, " ").trim()
        for (let i = 0; i < 4; i++)
            s = s.replace(/^(ko|ki|ke|ka|to|that|about|for|hai|karna hai|ke liye)\s+|\s+(ko|ki|ke|hai|karna hai|ke liye|ka)$/g, "").trim()
        return s ? s.charAt(0).toUpperCase() + s.slice(1) : ""
    }
    function onOff(t) { return /\b(off|band|bandh|hata|hatao|disable|nahi|stop|mat)\b/.test(t) ? false : /\b(on|chalu|chala|laga|lagao|enable|start|kar do|karo)\b/.test(t) ? true : "toggle" }
    function num(t) { const m = t.match(/(\d{1,3})\s*%?/); return m ? Number(m[1]) : undefined }

    // ── the rules ──
    function understand(t, raw) {
        let m
        // chit-chat
        if (/^(hi+|hello+|hey+|hii+|namaste|namaskar|yo|sup|kaise ho|kya haal|how are you)\b/.test(t))
            return { say: ["Hiii! 👋 Bol, kya karna hai aaj?", "Main badhiya! Tu bata, kya help karun? ✨", "Hello hello! Aaj kya plan hai? 😄"][Math.floor(Math.random() * 3)], expression: "happy" }
        if (/^(thanks|thank you|thx|shukriya|dhanyavad|love you|ily|good girl|nice|badhiya|awesome)\b/.test(t))
            return { say: ["Hehe, anytime! ♡", "Aww 🥹 Main hoon na!", "Bas bas, sharma jaungi. 😳"][Math.floor(Math.random() * 3)], expression: "affectionate" }
        if (/\b(kya kar sakti|what can you do|help|madad|commands)\b/.test(t))
            return { say: "Main ye sab kar sakti hoon:\n• \"5 baje mummy ko call yaad dilana\" / \"kal 9 baje gym\"\n• \"25 min focus\", \"10 min ka timer\", \"stopwatch\"\n• \"aaj kya hai\", \"gym ho gaya\"\n• \"volume 40\", \"brightness kam\", \"night light on\"\n• \"cyber theme\", \"screenshot\", \"firefox khol\"\n• \"weather\", \"system status\", \"gaana next\", \"2^10\"\n• \"note: …\" journal mein likhne ke liye", expression: "happy" }

        // confirmations-worthy power
        if (/\b(shutdown|shut down|power ?off|pc band|laptop band|computer band)\b/.test(t)) return { tool: "power", args: { action: "poweroff" } }
        if (/\b(restart|reboot)\b/.test(t)) return { tool: "power", args: { action: "reboot" } }
        if (/\b(suspend|sleep mode|so ja|sula do|sula de)\b/.test(t)) return { tool: "power", args: { action: "suspend" } }
        if (/\b(lock( screen| kar| karo| kar do)?|screen lock)\b/.test(t) && !/caffeine/.test(t)) return { tool: "lock", args: {} }

        // reminders + tasks (before timers, so "10 min baad yaad dilana" is a reminder)
        if (/\b(yaad|remind|reminder|todo|to do|task add|add task|note down)\b/.test(t) && !/^note\b/.test(t)) {
            const w = parseWhen(t)
            const title = cleanTitle(w ? w.rest : t)
            if (!title) return { say: "Kya yaad dilaun? Jaise: \"5 baje mummy ko call yaad dilana\"", expression: "curious" }
            return { tool: "add_task", args: { title: title, due: w?.due ?? "", priority: /\b(urgent|important|zaroori|jaruri)\b/.test(t) ? "high" : "normal" } }
        }
        if (/\b(aaj|today|kal|tomorrow|aage|upcoming|baaki|pending|saare|all)\b.*\b(kya hai|kya kaam|tasks?|kaam|plan|schedule)\b|^(tasks?|my tasks|mere tasks|kaam)$/.test(t))
            return { tool: "list_tasks", args: { when: /\b(kal|tomorrow|aage|upcoming)\b/.test(t) ? "upcoming" : /\b(saare|all|pending|baaki)\b/.test(t) ? "all" : "today" } }
        if ((m = t.match(/^(.+?)\s+(ho gaya|ho gya|hogaya|kar liya|done|complete|khatam)$/)) || (m = t.match(/^(?:done|complete|finish|finished)\s+(.+)$/)))
            return { tool: "complete_task", args: { title: m[1] } }
        if ((m = t.match(/^(?:delete|remove|hata do|hatao)\s+(?:task\s+)?(.+)$/))) return { tool: "remove_task", args: { title: m[1] } }

        // timers
        if (/\b(focus|pomodoro|padhai|study|deep work)\b/.test(t)) return { tool: "timer", args: { action: "focus", minutes: num(t) } }
        if (/\b(stopwatch)\b/.test(t)) return { tool: "timer", args: { action: "stopwatch" } }
        if (/\btimer\b/.test(t) && /\b(band|stop|rok|cancel|hata)\b/.test(t)) return { tool: "timer", args: { action: "stop" } }
        if (/\btimer\b/.test(t) && /\b(pause|ruk)\b/.test(t)) return { tool: "timer", args: { action: "pause" } }
        if (/\btimer\b/.test(t) && /\b(kitna|status|baaki|left)\b/.test(t)) return { tool: "timer", args: { action: "status" } }
        if ((m = t.match(/(\d+)\s*(sec|second|seconds|min|mins|minute|minutes|minat|ghanta|ghante|hour|hours|hr)\b.*\b(timer|alarm)\b|\b(timer|alarm)\b.*?(\d+)\s*(sec|second|min|mins|minute|minutes|ghanta|ghante|hour|hours|hr)?/))) {
            const n = Number(m[1] ?? m[5]), u = m[2] ?? m[6] ?? "min"
            return { tool: "timer", args: { action: "countdown", minutes: /sec/.test(u) ? n / 60 : /ghant|hour|hr/.test(u) ? n * 60 : n } }
        }

        // sound / screen
        if (/\b(mute|chup|silent kar)\b/.test(t)) return { tool: "set_volume", args: { mute: !/\bunmute\b/.test(t) } }
        if (/\bunmute\b/.test(t)) return { tool: "set_volume", args: { mute: false } }
        if (/\b(volume|awaaz|awaz|sound)\b/.test(t)) {
            const n = num(t)
            if (n !== undefined && !/\b(badha|zyada|up|increase|kam|down|decrease|ghata)\b/.test(t)) return { tool: "set_volume", args: { percent: n } }
            return { tool: "set_volume", args: { change: (/\b(kam|down|decrease|ghata|dheere|low)\b/.test(t) ? -1 : 1) * (n ?? 10) } }
        }
        if (/\b(brightness|roshni|screen (dim|bright))\b/.test(t)) {
            const n = num(t)
            if (n !== undefined && !/\b(badha|zyada|up|increase|kam|down|decrease|ghata)\b/.test(t)) return { tool: "set_brightness", args: { percent: n } }
            return { tool: "set_brightness", args: { change: (/\b(kam|down|decrease|ghata|dim|low)\b/.test(t) ? -1 : 1) * (n ?? 10) } }
        }
        if (/\bnight ?light|blue ?light|aankh\b/.test(t)) return { tool: "night_light", args: { on: onOff(t) } }
        if (/\b(caffeine|awake|jaagta|jagte|screen on rakh)\b/.test(t)) return { tool: "caffeine", args: { on: onOff(t) } }
        if (/\b(dnd|do not disturb|disturb mat|notifications? (band|off|on|chalu))\b/.test(t)) return { tool: "do_not_disturb", args: { on: /\b(notifications? (on|chalu))\b/.test(t) ? false : onOff(t) === "toggle" ? true : onOff(t) } }
        if (/\b(dark|light) mode\b/.test(t)) return { tool: "dark_mode", args: { on: /\bdark\b/.test(t) } }
        if (/\btheme\b/.test(t)) {
            const n = Themes.list.find(x => t.includes(x.id) || t.includes(x.name.toLowerCase()))
            return { tool: "theme", args: { name: n ? n.id : /\b(reset|hatao|default|apna|wapas)\b/.test(t) ? "reset" : t.replace(/\btheme\b/, "").trim() } }
        }
        if (/\b(screenshot|screen ?shot|ss le|ss lo)\b/.test(t)) return { tool: "screenshot", args: { mode: /\b(full|poori|whole|screen)\b/.test(t.replace(/screen ?shot/, "")) ? "screen" : /\bwindow\b/.test(t) ? "window" : "region" } }
        if (/\b(record|recording)\b/.test(t)) return { tool: "record_screen", args: { action: /\b(stop|band|rok)\b/.test(t) ? "stop" : "start", mode: /\b(full|poori|whole)\b/.test(t) ? "screen" : "region" } }

        // info
        if (/\b(weather|mausam|baarish|rain|temperature bahar|garmi|thand)\b/.test(t)) return { tool: "weather", args: {} }
        if (/\b(battery|cpu|ram|memory|system|status|temp|temperature|garam|uptime|pc kaisa)\b/.test(t)) return { tool: "system_status", args: {} }
        if (/\b(update|updates)\b/.test(t)) return { tool: "updates", args: { action: /\b(install|kar do|karo|chala)\b/.test(t) ? "install" : "check" } }
        if (/\b(speed ?test|net speed|internet speed|net kaisa)\b/.test(t)) return { tool: "speed_test", args: {} }

        // music
        if (/\b(gaana|gana|song|music|track|video|play|pause|next|previous|prev|agla|pichla)\b/.test(t)) {
            const a = /\b(next|agla|skip)\b/.test(t) ? "next" : /\b(previous|prev|pichla|back)\b/.test(t) ? "previous"
                    : /\b(pause|ruk|rok|band)\b/.test(t) ? "pause" : /\b(play|chala|chalu|bajao|resume)\b/.test(t) ? "play" : "status"
            return { tool: "music", args: { action: a } }
        }

        // shell panels
        if (/\bclipboard\b/.test(t)) return { tool: "open_panel", args: { name: "clipboard" } }
        if (/\b(overview|workspaces)\b/.test(t)) return { tool: "open_panel", args: { name: "overview" } }
        if (/\bwallpaper\b/.test(t)) return { tool: "open_panel", args: { name: "wallpaper" } }
        if (/\b(mixer)\b/.test(t)) return { tool: "open_panel", args: { name: "mixer" } }
        if (/^(settings|setting khol|open settings)/.test(t)) return { tool: "open_panel", args: { name: "settings" } }

        // journal
        if ((m = raw.match(/^(?:note|journal|diary|likh lo|likh le|yaad rakh(?:na)?)\s*[:\-]?\s*(.+)$/i))) return { tool: "journal", args: { text: m[1] } }

        // search, apps, maths
        if ((m = t.match(/^(?:search|google|dhundh|dhoondh|find)\s+(.+)$/)) || (m = t.match(/^(.+?)\s+(?:search karo|search kar|google karo|dhundh do)$/))) return { tool: "web_search", args: { query: m[1] } }
        if ((m = t.match(/^(?:open|launch|start|chala|run)\s+(.+)$/)) || (m = t.match(/^(.+?)\s+(?:khol|kholo|khol do|open karo|open kar|chala do|chalao|start karo)$/)))
            return { tool: "open_app", args: { name: m[1].replace(/\b(app|application)\b/g, "").trim() } }
        // "parso 3 baje dentist", "kal subah gym" → a task at that time
        const w = parseWhen(t)
        if (w && /\d|subah|shaam|sham|raat|dopahar|morning|evening|night/.test(t)) {
            const title = cleanTitle(w.rest)
            if (title && title.length > 1) return { tool: "add_task", args: { title: title, due: w.due, priority: "normal" } }
        }
        const expr = t.replace(/^(calculate|calc|kitna hai|kitna hota hai|what is|whats)\s+/, "").replace(/\s+(kitna hai|kitna hota hai|kya hai)$/, "")
        if (Extras.query(expr)?.length) return { tool: "calculate", args: { expression: expr } }
        return null
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Launcher extras. Each result: { name, comment, icon | glyph, _extra: true, run() }
//   maths        2^10/4   or   = sqrt(2)*pi
//   units        10 km to mi · 100 f to c · 5 gb in mb · 3 h to min
//   currency     100 usd to inr        (rates from frankfurter.dev, daily)
//   emoji        :fire
//   web search   ?what to search       (and a last row under app results)
// Enter copies the answer (or the emoji) to the clipboard.
Singleton {
    id: root

    function copy(text, what) {
        Quickshell.clipboardText = text
        Quickshell.execDetached(["sh", "-c", 'command -v wl-copy >/dev/null && printf "%s" "$1" | wl-copy', "sh", text])
        Quickshell.execDetached(["notify-send", "-a", "NullRoot", "-t", "2000", "Copied", what ?? text])
    }
    function row(name, comment, icon, run, glyph) {
        return { name: name, comment: comment, icon: icon, glyph: glyph ?? "", _extra: true, run: run }
    }
    function nice(n) {
        if (!isFinite(n)) return String(n)
        if (Math.abs(n) >= 1e15 || (Math.abs(n) < 1e-6 && n !== 0)) return n.toExponential(6).replace(/\.?0+e/, "e")
        return String(Math.round(n * 1e10) / 1e10)
    }

    // null = not ours (show apps); [] = ours but nothing yet
    function query(text) {
        const t = text.trim()
        if (!t) return null
        if (t.startsWith("@")) return [row(t.length > 1 ? "Ask Momo: " + t.slice(1).trim() : "Talk to Momo", "Enter sends it to her", "pets",
                                           () => { if (t.length > 1) MomoBrain.ask(t.slice(1).trim()); Momo.openPanel("chat") })]
        if (t.startsWith(":")) return emoji(t.slice(1))
        if (t.startsWith("?")) return t.length > 1 ? [web(t.slice(1).trim())] : []
        if (t.startsWith("=")) { const v = calc(t.slice(1)); return v === null ? [] : [answer(t.slice(1), v)] }
        const c = convert(t)
        if (c) return c
        if (/[0-9)]/.test(t) && (/[-+*/^%(]/.test(t.replace(/^-/, "")) || /\bpercent\b/i.test(t)) && /^[0-9a-z+\-*/^%().,\s]+$/i.test(t)) {
            const v = calc(t)
            if (v !== null) return [answer(t, v)]
        }
        return null
    }
    function answer(expr, v) {
        const s = nice(v)
        return row(s, expr.trim() + "  ·  Enter copies", "calculate", () => copy(s))
    }
    function web(q) {
        return row("Search the web for “" + q + "”", "Opens your browser", "travel_explore",
                   () => Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "browser",
                                                  "https://duckduckgo.com/?q=" + encodeURIComponent(q)]))
    }

    // ── maths: a small parser (no eval) ──
    function calc(src) {
        let s = src.toLowerCase().replace(/,/g, "").replace(/×/g, "*").replace(/÷/g, "/")
        // percentages: "15% of 2400", "15 percent of 2400", "2400 ka 15%", "2400 + 18%" (add/remove a percent)
        s = s.replace(/(\d*\.?\d+)\s*(?:%|percent|pct)\s*(?:of|ka|ki|ke)\s*/g, "($1/100)*")
             .replace(/(\d*\.?\d+)\s*(?:ka|ki|ke|of)\s*(\d*\.?\d+)\s*(?:%|percent)/g, "$1*($2/100)")
             .replace(/^(.+?)\s*([-+])\s*(\d*\.?\d+)\s*%\s*$/, "($1)*(1$2$3/100)")
             .replace(/(\d*\.?\d+)\s*percent/g, "$1%")
        const toks = s.match(/\d*\.?\d+(e[-+]?\d+)?|[a-z]+|\*\*|[-+*/^%()]/g)
        if (!toks || toks.join("") !== s.replace(/\s+/g, "")) return null
        let i = 0
        const fns = { sqrt: Math.sqrt, sin: x => Math.sin(x), cos: Math.cos, tan: Math.tan, abs: Math.abs,
                      log: Math.log10, ln: Math.log, round: Math.round, floor: Math.floor, ceil: Math.ceil, exp: Math.exp }
        const consts = { pi: Math.PI, e: Math.E }
        const peek = () => toks[i], next = () => toks[i++]
        function primary() {
            const t = next()
            if (t === undefined) throw 0
            if (t === "(") { const v = expr(); if (next() !== ")") throw 0; return v }
            if (t === "-") return -power()
            if (t === "+") return power()
            if (/^[\d.]/.test(t)) return parseFloat(t)
            if (consts[t] !== undefined) return consts[t]
            if (fns[t]) { if (peek() === "(") { next(); const v = expr(); if (next() !== ")") throw 0; return fns[t](v) } return fns[t](power()) }
            throw 0
        }
        function postfix() { let v = primary(); while (peek() === "%") { next(); v = v / 100 } return v }
        function power() { const b = postfix(); if (peek() === "^" || peek() === "**") { next(); return Math.pow(b, power()) } return b }
        function term() {
            let v = power()
            while (peek() === "*" || peek() === "/" || (peek() && /^[\d.(a-z]/.test(peek()))) {
                const op = /^[\d.(a-z]/.test(peek()) ? "*" : next()     // 2pi, 3(4+1)
                const r = power(); v = op === "*" ? v * r : v / r
            }
            return v
        }
        function expr() { let v = term(); while (peek() === "+" || peek() === "-") { const op = next(); const r = term(); v = op === "+" ? v + r : v - r } return v }
        try { const v = expr(); return i === toks.length && isFinite(v) ? v : null } catch (e) { return null }
    }

    // ── units ──
    readonly property var units: ({
        // length (m)
        mm: ["length", 0.001], cm: ["length", 0.01], m: ["length", 1], km: ["length", 1000],
        in: ["length", 0.0254], inch: ["length", 0.0254], ft: ["length", 0.3048], feet: ["length", 0.3048], yd: ["length", 0.9144], mi: ["length", 1609.344], mile: ["length", 1609.344],
        // weight (g)
        mg: ["mass", 0.001], g: ["mass", 1], kg: ["mass", 1000], t: ["mass", 1e6], oz: ["mass", 28.349523125], lb: ["mass", 453.59237], lbs: ["mass", 453.59237],
        // volume (l)
        ml: ["volume", 0.001], l: ["volume", 1], gal: ["volume", 3.785411784], cup: ["volume", 0.2365882365], floz: ["volume", 0.0295735295625],
        // time (s)
        ms: ["time", 0.001], s: ["time", 1], sec: ["time", 1], min: ["time", 60], h: ["time", 3600], hr: ["time", 3600], day: ["time", 86400], days: ["time", 86400], week: ["time", 604800], year: ["time", 31557600],
        // data (bytes; 1 KB = 1000, 1 KiB = 1024)
        b: ["data", 1], kb: ["data", 1e3], mb: ["data", 1e6], gb: ["data", 1e9], tb: ["data", 1e12],
        kib: ["data", 1024], mib: ["data", 1048576], gib: ["data", 1073741824], tib: ["data", 1099511627776],
        // speed (m/s)
        kmh: ["speed", 1 / 3.6], mph: ["speed", 0.44704], mps: ["speed", 1], knot: ["speed", 0.514444],
        // area (m²)
        sqm: ["area", 1], sqft: ["area", 0.09290304], acre: ["area", 4046.8564224], ha: ["area", 10000],
        // temperature handled apart
        c: ["temp", 0], f: ["temp", 0], k: ["temp", 0]
    })
    function convert(t) {
        const m = t.toLowerCase().match(/^(-?[\d.,]+)\s*([a-z°/]+)\s+(?:to|in|into|as)\s+([a-z°/]+)$/)
        if (!m) return null
        const n = parseFloat(m[1].replace(/,/g, "")), a = m[2].replace("°", "").replace("km/h", "kmh"), b = m[3].replace("°", "").replace("km/h", "kmh")
        if (isNaN(n)) return null
        // currency: three-letter codes
        if (/^[a-z]{3}$/.test(a) && /^[a-z]{3}$/.test(b) && !units[a] && !units[b]) return money(n, a.toUpperCase(), b.toUpperCase())
        const ua = units[a], ub = units[b]
        if (!ua || !ub || ua[0] !== ub[0]) return null
        let v
        if (ua[0] === "temp") {
            const toC = { c: x => x, f: x => (x - 32) * 5 / 9, k: x => x - 273.15 }[a], fromC = { c: x => x, f: x => x * 9 / 5 + 32, k: x => x + 273.15 }[b]
            v = fromC(toC(n))
        } else v = n * ua[1] / ub[1]
        const s = nice(Math.round(v * 1e6) / 1e6) + " " + (ua[0] === "temp" ? "°" + b.toUpperCase() : m[3])
        return [row(s, m[1] + " " + m[2] + "  ·  Enter copies", "straighten", () => copy(nice(Math.round(v * 1e6) / 1e6), s))]
    }

    // ── currency (rates cached for the day) ──
    property var rates: ({})          // base -> { at, rates }
    property string wanted: ""
    function money(n, from, to) {
        const r = rates[from]
        if (!r || Date.now() - r.at > 12 * 3600 * 1000) { fetchRates(from); return [row("Getting exchange rates…", from + " → " + to, "currency_exchange", () => {})] }
        const rate = from === to ? 1 : r.rates[to]
        if (!rate) return [row("Unknown currency " + to, "Rates come from the European Central Bank", "currency_exchange", () => {})]
        const v = (n * rate).toFixed(2)
        return [row(v + " " + to, n + " " + from + "  ·  1 " + from + " = " + rate + " " + to + "  ·  Enter copies", "currency_exchange", () => copy(v, v + " " + to))]
    }
    function fetchRates(base) {
        if (fx.running) return
        wanted = base
        fx.command = ["curl", "-sfL", "--max-time", "10", "https://api.frankfurter.dev/v1/latest?from=" + base]
        fx.running = true
    }
    signal ratesArrived()
    Process {
        id: fx
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text), r = Object.assign({}, root.rates)
                    r[root.wanted] = { at: Date.now(), rates: d.rates }
                    root.rates = r
                    root.ratesArrived()
                } catch (e) {}
            }
        }
    }

    // ── emoji ──
    property var emojis: []
    property bool emojiLoading: false
    function emoji(q) {
        if (!emojis.length) { if (!emojiLoading) { emojiLoading = true; emojiProc.running = true } return [] }
        q = q.trim().toLowerCase()
        const hits = q ? emojis.filter(e => e[1].includes(q)).sort((a, b) => (b[1].startsWith(q) - a[1].startsWith(q)) || a[1].length - b[1].length) : emojis
        return hits.slice(0, 40).map(e => row(e[1].replace(/\b\w/g, c => c.toUpperCase()), "Enter copies", "", () => copy(e[0], e[0] + "  " + e[1]), e[0]))
    }
    signal emojisArrived()
    Process {
        id: emojiProc
        command: ["python3", Quickshell.shellDir + "/scripts/emoji.py"]
        stdout: StdioCollector { onStreamFinished: { try { root.emojis = JSON.parse(text) } catch (e) {} root.emojiLoading = false; root.emojisArrived() } }
    }
}

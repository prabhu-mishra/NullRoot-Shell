pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../config"

// Live data for the newer desktop widgets. Each source only runs while a
// widget that needs it is on the desktop.
Singleton {
    id: root
    readonly property string tool: Quickshell.shellDir + "/scripts/widgetdata.py"
    readonly property bool on: Config.o.widgetsEnabled
    function has(t) { return (on && Widgets.onDesktop(t) && !Widgets.hiddenByMode(t)) || Widgets.lockHas(t) }

    // ── network speed from /proc/net/dev, once a second ──
    property real rx: 0                  // bytes/s
    property real tx: 0
    property var rxHist: []              // last 60 s
    property var txHist: []
    property var lastNet: null
    function rate(b) {
        if (b < 1024) return Math.round(b) + " B/s"
        if (b < 1048576) return (b / 1024).toFixed(b < 10240 ? 1 : 0) + " KB/s"
        return (b / 1048576).toFixed(1) + " MB/s"
    }
    FileView { id: netdev; path: "/proc/net/dev" }
    Timer {
        interval: 1000; repeat: true; running: root.has("network")
        onTriggered: {
            netdev.reload()
            let r = 0, t = 0
            for (const l of netdev.text().split("\n").slice(2)) {
                const m = l.trim().split(/[:\s]+/)
                if (m.length < 10 || m[0] === "lo" || /^(docker|veth|br-|virbr)/.test(m[0])) continue
                r += Number(m[1]); t += Number(m[9])
            }
            const now = Date.now()
            if (root.lastNet) {
                const s = (now - root.lastNet.at) / 1000
                root.rx = Math.max(0, (r - root.lastNet.r) / s)
                root.tx = Math.max(0, (t - root.lastNet.t) / s)
                root.rxHist = root.rxHist.concat([root.rx]).slice(-60)
                root.txHist = root.txHist.concat([root.tx]).slice(-60)
            }
            root.lastNet = { r: r, t: t, at: now }
        }
    }

    // ── temperatures ──
    property var thermal: ({})
    Process { id: thermalP; command: ["python3", "-I", root.tool, "thermal"]
        stdout: StdioCollector { onStreamFinished: { try { root.thermal = JSON.parse(text) } catch (e) {} } } }
    Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: root.has("thermal"); onTriggered: if (!thermalP.running) thermalP.running = true }
    function setProfile(p) {
        Quickshell.execDetached(thermal.ppd ? ["powerprofilesctl", "set", p]
            : ["sh", "-c", "echo " + p + " | pkexec tee /sys/firmware/acpi/platform_profile"])
        later.restart()
    }
    Timer { id: later; interval: 1200; onTriggered: thermalP.running = true }

    // ── system info card ──
    property var fetch: ({})
    Process { id: fetchP; command: ["python3", "-I", root.tool, "fetch"]
        stdout: StdioCollector { onStreamFinished: { try { root.fetch = JSON.parse(text) } catch (e) {} } } }
    Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: root.has("fetch"); onTriggered: fetchP.running = true }

    // ── steam ──
    property var steam: ({ installed: true, games: [] })
    Process { id: steamP; command: ["python3", "-I", root.tool, "steam"]
        stdout: StdioCollector { onStreamFinished: { try { root.steam = JSON.parse(text) } catch (e) {} } } }
    Timer { interval: 300000; repeat: true; triggeredOnStart: true; running: root.has("games"); onTriggered: steamP.running = true }
    function play(id) { Qt.openUrlExternally("steam://rungameid/" + id) }

    // ── github, per username ──
    property var github: ({})            // user -> data
    property var ghQueue: []
    function githubFor(user) {
        if (!user) return null
        if (github[user] === undefined && !ghQueue.includes(user)) { ghQueue = ghQueue.concat([user]); ghNext() }
        return github[user] ?? null
    }
    function ghNext() {
        if (ghP.running || !ghQueue.length) return
        ghP.user = ghQueue[0]
        ghP.command = ["python3", "-I", tool, "github", ghP.user]
        ghP.running = true
    }
    Process {
        id: ghP
        property string user
        stdout: StdioCollector {
            onStreamFinished: {
                const g = Object.assign({}, root.github)
                try { g[ghP.user] = JSON.parse(text) } catch (e) { g[ghP.user] = { error: "Couldn't read it" } }
                root.github = g
            }
        }
        onExited: { root.ghQueue = root.ghQueue.slice(1); root.ghNext() }
    }
    Timer { interval: 3600000; repeat: true; running: root.has("github"); onTriggered: { const us = Object.keys(root.github); root.github = ({}); for (const u of us) root.githubFor(u) } }

    // ── lyrics: synced lines from lrclib.net for the playing song ──
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property string song: player ? (player.trackArtist + " — " + player.trackTitle) : ""
    property var lyrics: []              // [{ t: seconds, text }]
    property string lyricsState: ""      // "", loading, none, plain
    property var lyricsCache: ({})
    onSongChanged: if (has("lyrics")) loadLyrics()
    function loadLyrics() {
        if (!player || !player.trackTitle) { lyrics = []; lyricsState = ""; return }
        if (lyricsCache[song]) { lyrics = lyricsCache[song].lines; lyricsState = lyricsCache[song].state; return }
        lyrics = []; lyricsState = "loading"
        const q = s => encodeURIComponent(s ?? "")
        let url = "https://lrclib.net/api/get?artist_name=" + q(player.trackArtist) + "&track_name=" + q(player.trackTitle)
        if (player.trackAlbum) url += "&album_name=" + q(player.trackAlbum)
        if (player.length > 0) url += "&duration=" + Math.round(player.length)
        lrcP.key = song
        lrcP.command = ["curl", "-fsS", "--max-time", "10", "-A", "nullroot-widgets", url]
        lrcP.running = true
    }
    Process {
        id: lrcP
        property string key
        stdout: StdioCollector {
            onStreamFinished: {
                let lines = [], st = "none"
                try {
                    const j = JSON.parse(text)
                    if (j.syncedLyrics) {
                        for (const l of j.syncedLyrics.split("\n")) {
                            const m = l.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s?(.*)$/)
                            if (m) lines.push({ t: Number(m[1]) * 60 + Number(m[2]), text: m[3] })
                        }
                        st = lines.length ? "synced" : "none"
                    } else if (j.plainLyrics) {
                        lines = j.plainLyrics.split("\n").map(x => ({ t: -1, text: x })); st = "plain"
                    }
                } catch (e) {}
                const c = Object.assign({}, root.lyricsCache); c[lrcP.key] = { lines: lines, state: st }; root.lyricsCache = c
                if (lrcP.key === root.song) { root.lyrics = lines; root.lyricsState = st }
            }
        }
        onExited: code => { if (code !== 0 && lrcP.key === root.song) root.lyricsState = "none" }
    }
    Connections { target: Widgets; function onItemsChanged() { if (root.has("lyrics") && !root.lyrics.length && root.lyricsState === "") root.loadLyrics() } }

    // ── audio visualiser via cava ──
    property var bars: []                // 0..1 each
    property bool cavaMissing: false
    // the notch shows bars while something plays (not in Developer mode)
    readonly property bool notchWants: Theme.barless && Mpris.players.values.some(p => p.isPlaying)
    readonly property int barCount: 32
    Process {
        id: cavaP
        running: (root.has("visualiser") || root.notchWants) && !root.cavaMissing
        command: ["sh", "-c", 'command -v cava >/dev/null || { echo MISSING; exit 0; }; '
            + 'f=$(mktemp); printf "[general]\\nbars = ' + root.barCount + '\\nframerate = 40\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = 100\\n" > "$f"; exec cava -p "$f"']
        stdout: SplitParser {
            onRead: l => {
                if (l === "MISSING") { root.cavaMissing = true; return }
                root.bars = l.split(";").filter(x => x !== "").map(x => Number(x) / 100)
            }
        }
        onRunningChanged: if (!running) root.bars = []
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Theme presets: a wallpaper drawn by scripts/themes.py plus matching
// colours, font, corners and focus border. Applying one remembers what it
// replaced, so "Your wallpaper" brings your own look back.
Singleton {
    id: root
    readonly property string dir: Quickshell.env("HOME") + "/.local/share/nullroot/themes"
    readonly property string script: Quickshell.shellDir + "/scripts/themes.py"
    readonly property string mono: "JetBrainsMono Nerd Font"

    readonly property var list: builtins.concat(userThemes)
    // themes you added (scripts/usertheme.py, ~/.config/nullroot/themes)
    property var userThemes: []
    readonly property string userScript: Quickshell.shellDir + "/scripts/usertheme.py"
    property string installMsg: ""
    function loadUser() { userLister.running = true }
    function install(url) {
        if (installer.running || !url.trim()) return
        installMsg = "Downloading…"
        installer.command = ["python3", "-I", userScript, "install", url.trim()]
        installer.running = true
    }
    function removeUser(id) {
        if (Config.o.theme === id) reset()
        remover.command = ["python3", "-I", userScript, "remove", id]
        remover.running = true
    }
    Process { id: userLister; running: true; command: ["python3", "-I", root.userScript, "list"]
        stdout: StdioCollector { onStreamFinished: { try { root.userThemes = JSON.parse(text) } catch (e) {} } } }
    Process {
        id: installer
        property string err: ""
        stdout: StdioCollector { onStreamFinished: { try { const t = JSON.parse(text); root.installMsg = "Added " + t.name; root.loadUser() } catch (e) {} } }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) root.installMsg = text.trim().split("\n").pop() }
    }
    Process { id: remover; onExited: root.loadUser() }

    readonly property var builtins: [
        { id: "battleground", name: "Battleground", icon: "paragliding", desc: "Airdrop at dusk",
          seed: "#e0a040", dark: true, scheme: "scheme-vibrant", font: "Roboto Condensed", rounding: 0.6, barRadius: 8, border: "comet" },
        { id: "tactical", name: "Tactical", icon: "my_location", desc: "Radar, callouts, two teams",
          seed: "#5b8fd6", dark: true, scheme: "scheme-tonal-spot", font: "Roboto Condensed", rounding: 0.3, barRadius: 4, border: "solid" },
        { id: "fortress", name: "Fortress", icon: "fort", desc: "A bright fantasy keep",
          seed: "#9b5de5", dark: false, scheme: "scheme-vibrant", font: "Roboto", rounding: 1.0, barRadius: 16, border: "flow" },
        { id: "clay", name: "Clay", icon: "terminal", desc: "Warm terminal, clay orange",
          seed: "#d97757", dark: true, scheme: "scheme-fidelity", font: mono, rounding: 0.7, barRadius: 10, border: "still" },
        { id: "cyber", name: "Cyber", icon: "shield_lock", desc: "Neon green on black",
          seed: "#3ddc84", dark: true, scheme: "scheme-fidelity", font: mono, rounding: 0.25, barRadius: 2, border: "flow" },
        { id: "developer", name: "Developer", icon: "code", desc: "Braces, branches, night blue",
          seed: "#7aa2f7", dark: true, scheme: "scheme-tonal-spot", font: mono, rounding: 0.8, barRadius: 12, border: "comet" }
    ]
    readonly property var keys: ["darkMode", "scheme", "fontFamily", "rounding", "barRadius", "borderStyle"]
    function find(id) { return list.find(t => t.id === id) ?? null }
    function wall(id) { const u = userThemes.find(t => t.id === id); return u ? u.wallpaper : dir + "/" + id + ".png" }
    readonly property var active: find(Config.o.theme)

    // what the colour generator should start from
    function source() {
        const t = active
        return t && Wallpapers.current === wall(t.id) ? t.seed : Wallpapers.still
    }

    property bool ready: false            // previews drawn
    property string pending: ""
    function ensure() { if (!drawer.running && !ready) drawer.running = true }

    // the intro (modules/wallpaper/ThemeIntro.qml) listens for this
    signal applied(var theme)

    function apply(id) {
        const t = find(id)
        if (!t) return
        if (!t.user && (drawer.running || !ready)) { pending = id; ensure(); return }
        if (!Config.o.theme) {
            const b = { wallpaper: Wallpapers.current }
            for (const k of keys) b[k] = Config.o[k]
            Config.set("themeBackup", b)
        }
        Config.set("theme", t.id)
        Config.set("palette", "wallpaper")
        Config.set("darkMode", t.dark)
        Config.set("scheme", t.scheme)
        Config.set("fontFamily", t.font)
        Config.set("rounding", t.rounding)
        Config.set("barRadius", t.barRadius)
        Config.set("borderStyle", t.border)
        Wallpapers.set(wall(t.id))
        ColorGen.generate()
        if (Config.o.themeIntro) applied(t)
    }
    function reset() {
        const b = Config.o.themeBackup
        Config.set("theme", "")
        if (b) {
            for (const k of keys) if (b[k] !== undefined) Config.set(k, b[k])
            if (b.wallpaper) Wallpapers.set(b.wallpaper)
        }
        Config.set("themeBackup", null)
        ColorGen.generate()
    }

    Process {
        id: drawer
        command: ["python3", "-I", root.script, root.dir]
        onExited: code => {
            root.ready = code === 0
            if (code !== 0) Quickshell.execDetached(["notify-send", "-a", "NullRoot", "Couldn't draw the theme wallpapers", "Is rsvg-convert (librsvg) installed?"])
            if (root.ready && root.pending) { const p = root.pending; root.pending = ""; root.apply(p) }
        }
    }
}

//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "modules/bar"
import "modules/wallpaper"
import "modules/overview"
import "modules/clipboard"
import "modules/capture"
import "modules/island"
import "modules/companion"
import "modules/launcher"
import "modules/controlcenter"
import "modules/notifications"
import "modules/osd"
import "modules/lock"
import "modules/session"
import "modules/widgets"
import "modules/settings"
import "config"
import "modules/keybinds"
import "modules/packages"
import "modules/screensaver"
import "modules/welcome"
import "modules/windows"
import "modules/agents"
import "modules/dictation"
import "services"

ShellRoot {
    Component.onCompleted: { ColorGen.init(); Notifs.init(); HyprOpts.refresh(); NightLight.check(); Idle.caffeine; Weather.refresh(); Updates.count; Clipboard.available; Momo.enabled; Layouts.current; Gestures.list; Agents.list }

    Variants { model: Quickshell.screens; WallpaperLayer {} }
    Variants { model: Quickshell.screens; Desktop {} }
    Variants { model: Quickshell.screens; Bar {} }

    Switcher {}
    Launcher {}
    Overview {}
    ClipboardPanel {}
    CaptureBar {}
    ShotCard {}
    ThemeIntro {}
    ControlCenter {}
    NotifCenter {}
    Popups {}
    Osd {}
    Variants { model: Quickshell.screens; Notch {} }
    DynamicIsland {}
    MomoPanel {}
    MomoPeek {}
    Session {}
    Lock {}
    SettingsWindow {}
    Cheatsheet {}
    PackagesPanel {}
    Screensaver {}
    Welcome {}
    FloatBar {}
    AgentsPanel {}
    DictationPill {}

    // ── IPC: qs -p ~/NullRoot-Shell ipc call <target> <function> ──
    IpcHandler {
        target: "launcher"
        function toggle(): void { Ui.toggle("launcher") }
        // what the launcher would show for some text (first rows)
        function query(text: string): string {
            const r = Plugins.query(text) ?? Extras.query(text) ?? Apps.query(text)
            return r.slice(0, 5).map(x => x.name + (x.comment ? "  |  " + x.comment : "")).join("\n")
        }
    }
    IpcHandler {
        target: "wallpaper"
        function toggle(): void { Ui.toggle("wallpaper") }
        function random(): void { Wallpapers.random() }
        function set(path: string): void { Wallpapers.set(path) }
        // look for broken pictures (Settings → Wallpaper shows what it found)
        function check(): void { Ui.wallCheck = true; Ui.openSettings("wallpaper") }
    }
    IpcHandler {
        target: "controlcenter"
        function toggle(): void { Ui.toggle("cc") }
        // qs -p ~/NullRoot-Shell ipc call controlcenter page wifi   (main | wifi | bluetooth | phones | android | ports | sound | speedtest)
        function page(name: string): void { Ui.ccPage = name; Ui.open("cc") }
        // edit the quick toggles
        function edit(): void { Ui.ccPage = "main"; Ui.open("cc"); Ui.ccEdit = true }
    }
    IpcHandler {
        target: "keybinds"
        function toggle(): void { Ui.toggle("keybinds") }
    }
    IpcHandler {
        target: "packages"
        function toggle(): void { Ui.toggle("packages") }
        // qs -p ~/NullRoot-Shell ipc call packages search obsidian
        function search(text: string): void { Ui.pkgQuery = text; Ui.open("packages") }
        // everything about one package: qs -c nullroot ipc call packages info yay
        function info(name: string): void { Ui.pkgInfo = name; Ui.open("packages") }
        // an AppImage: a file asks Add / Run once, an https link or GitHub page is added, words search the catalogue: qs -c nullroot ipc call packages appimage ~/Downloads/App.AppImage
        function tab(name: string): void { Ui.pkgTab = name; Ui.open("packages") }
        function appimage(target: string): void { Ui.pkgAppImage = target; Ui.open("packages") }
    }
    IpcHandler {
        target: "screensaver"
        function start(): void { Idle.showSaver() }
        function stop(): void { Idle.saver = false }
    }
    IpcHandler {
        target: "welcome"
        function open(): void { Ui.open("welcome") }
    }
    IpcHandler {
        target: "layouts"
        // this workspace: tiling → scrolling → floating
        function cycle(): void { Layouts.cycle(1) }
        function back(): void { Layouts.cycle(-1) }
        function set(mode: string): void { Layouts.set(Layouts.current, mode) }
    }
    IpcHandler {
        target: "windows"
        function minimize(): void { Wins.minimize(null) }
        function restore(): void { Wins.restoreLast() }
        function maximize(): void { Wins.maximize(null) }
    }
    IpcHandler {
        target: "dictation"
        // scripts/dictate.sh reports: listening | working | done:<text> | setup | idle
        function state(s: string): void { Dictation.set(s) }
        function toggle(): void { Dictation.toggle() }
    }
    IpcHandler {
        target: "agents"
        function toggle(): void { Ui.toggle("agents") }
        // the drop-down console (Super + `)
        function dropdown(): void { Agents.dropdown() }
    }
    IpcHandler {
        target: "session"
        function toggle(): void { Ui.toggle("session") }
    }
    IpcHandler {
        target: "claude"
        // from scripts/claude_hook.py: the hook's JSON (base64), its process tree, a request id
        function event(b64: string, pids: string, rid: string): void { ClaudeWatch.event(b64, pids) }
        function ask(b64: string, pids: string, rid: string): void { ClaudeWatch.ask(b64, pids, rid) }
        function expired(b64: string, pids: string, rid: string): void { ClaudeWatch.expired(b64, pids, rid) }
        // a pretend session with a permission request, to see the dock
        function test(): void { ClaudeWatch.test() }
        // answer the oldest request (or a given one): allow | always | deny | stop | terminal
        function answer(how: string): void { if (ClaudeWatch.asks.length) ClaudeWatch.answer(ClaudeWatch.asks[0].rid, how) }
        // the notch's Claude tab: Bit and your sessions
        function tab(): void { Ui.notchTab("claude") }
        // what Bit shows: "<mood> <tool>" ("working bash", "thinking -", "asking -"), then a line per session
        function status(): string { return [ClaudeWatch.mood + " " + (ClaudeWatch.tool || "-")].concat(ClaudeWatch.sessions.map(s => s.project + " " + s.state + (s.act ? " " + s.act : "") + " " + s.id)).join("\n") }
        function pending(): string { return JSON.stringify(ClaudeWatch.asks.map(a => ({ rid: a.rid, project: a.project, tool: a.tool }))) }
    }
    IpcHandler {
        target: "lock"
        function lock(): void { LockState.lock() }
        // the lock screen without locking, to see its widgets
        function preview(): void { Ui.lockEdit = false; Ui.lockPreview = !Ui.lockPreview }
        // arrange its widgets: drag, size, style, add, remove
        function edit(): void { Ui.lockEdit = true; Ui.lockPreview = true }
    }
    IpcHandler {
        target: "volume"
        // qs -c nullroot ipc call volume boost on|off · get
        function boost(on: string): void { Audio.setBoost(on === "on" || on === "true" || on === "1") }
        function get(): string { return Math.round((Audio.sink?.audio?.volume ?? 0) * 100) + "%" + (Audio.sink?.audio?.muted ? " muted" : "") + " (max " + Math.round(Audio.maxVolume * 100) + "%)" }
    }
    IpcHandler {
        target: "brightness"
        function up(): void { Brightness.step(0.05) }
        function down(): void { Brightness.step(-0.05) }
        function set(percent: int): void { Brightness.set(percent / 100) }
    }
    IpcHandler {
        target: "bar"
        // qs -p ~/NullRoot-Shell ipc call bar style strip   (islands, strip, notch, island)
        function style(name: string): void { Settings.setBarStyle(name) }
        // notch / island types: open or close it (bind it to a key)
        function open(): void { Ui.notchToggle() }
        // the charging pop-up without touching the charger: in | out
        function charging(plug: string): void { Ui.chargePeek(plug !== "out") }
    }
    IpcHandler {
        target: "settings"
        // qs -p ~/NullRoot-Shell ipc call settings toggle
        function toggle(): void { Ui.settingsOpen = !Ui.settingsOpen }
        function open(page: string): void { Ui.openSettings(page) }
        // open Settings with something typed in its search
        function search(text: string): void { Ui.openSettings(""); SettingsIndex.ask(text) }
        // what that search finds, one per line
        function find(text: string): string { return SettingsIndex.search(text).map(e => e.title + "  |  " + e.where).join("\n") }
        // open Settings at one setting
        function at(page: string, title: string): void { SettingsIndex.go(page, title) }
    }
    IpcHandler {
        target: "momo"
        // Super+M · qs -p ~/NullRoot-Shell ipc call momo ask "25 min focus"
        function toggle(): void { Ui.toggle("momo") }
        function ask(text: string): void { MomoBrain.ask(text) }
        function say(text: string): void { Momo.say(text, "happy", 0, 1) }
        function type(text: string): void { Momo.type(text) }
        function last(): string { const c = MomoBrain.chat; return c.length ? c[c.length - 1].text : "" }
    }
    IpcHandler {
        target: "theme"
        // qs -p ~/NullRoot-Shell ipc call theme apply cyber   ·   theme reset   ·   theme list
        function apply(id: string): void { Themes.apply(id) }
        function reset(): void { Themes.reset() }
        // re-make the palette (shell, kitty, Hyprland borders, starship, zsh)
        function reload(): void { ColorGen.generate() }
        // just the intro animation, nothing changes
        function intro(id: string): void { const t = Themes.find(id); if (t) Themes.applied(t) }
        function list(): string { return Themes.list.map(t => t.id).join(" ") }
        function current(): string { return Themes.active?.id ?? "" }
    }
    IpcHandler {
        target: "capture"
        // Print: the capture bar · Shift+Print: region now · record / stop
        function toggle(): void { Ui.toggle("capture") }
        function region(): void { Capture.shot("region", false) }
        function window(): void { Capture.shot("window", false) }
        function screen(): void { Capture.shot("screen", false) }
        function record(): void { Capture.record("region") }
        function stop(): void { Capture.stop() }
        // capture.sh calls this after a screenshot: show the preview card
        function shown(file: string): void { Capture.shown(file) }
    }
    IpcHandler {
        target: "clipboard"
        // Super+V
        function toggle(): void { Ui.toggle("clipboard") }
    }
    IpcHandler {
        target: "overview"
        // Super+Tab
        function toggle(): void { if (Ui.panel === "overview") Ui.close(); else { Ui.overviewSwitch = false; Ui.open("overview") } }
        // the window switcher (Super+Tab, system/hyprland/keys.lua):
        // switcher opens it (or steps), step moves the pick, pick goes there, cancel closes
        function switcher(dir: int): void { Ui.switchWindows(dir) }
        function step(dir: int): void { Ui.overviewStep(dir) }
        function pick(): void { Ui.overviewPick() }
        function cancel(): void { Ui.close() }
    }
    IpcHandler {
        target: "nightlight"
        // qs -p ~/NullRoot-Shell ipc call nightlight toggle | temp 3500
        function toggle(): void { NightLight.toggle() }
        function temp(kelvin: int): void { Config.set("nightTemp", kelvin) }
    }
    // qs -p ~/NullRoot-Shell ipc call shell reload   (Super + Ctrl + R)
    IpcHandler {
        target: "shell"
        function reload(): void { Ui.reloadShell() }
    }
    // Normal or Developer mode (services/Modes.qml)
    IpcHandler {
        target: "mode"
        function set(mode: string): void { Modes.set(mode) }
        function toggle(): void { Modes.toggle() }
        function get(): string { return Config.o.mode }
    }
    IpcHandler {
        target: "caffeine"
        function toggle(): void { Idle.toggleCaffeine() }
    }
    IpcHandler {
        target: "speedtest"
        // qs -p ~/NullRoot-Shell ipc call speedtest start | stop   (opens the page)
        function start(): void { Ui.ccPage = "speedtest"; Ui.open("cc"); SpeedTest.start() }
        function stop(): void { SpeedTest.stop() }
    }
    IpcHandler {
        target: "plugins"
        // qs -p ~/NullRoot-Shell ipc call plugins reload | list | enable <id> | disable <id>
        function reload(): void { Plugins.reload() }
        function settings(id: string): void { Plugins.openSettings(id) }
        function list(): string { return Plugins.all.map(p => (Plugins.isEnabled(p.id) ? "on  " : "off ") + p.id).join("\n") }
        function enable(id: string): void { Plugins.setEnabled(id, true) }
        function disable(id: string): void { Plugins.setEnabled(id, false) }
        function scan(): void { Plugins.scan() }
        // what the launcher would show for this text, e.g. query "!hello"
        function query(text: string): string { return JSON.stringify(Plugins.query(text)) }
    }
    IpcHandler {
        target: "widgets"
        function edit(): void { Ui.widgetEdit = !Ui.widgetEdit }
        // the add-widgets panel
        function add(): void { Ui.widgetGallery = !Ui.widgetGallery }
        // put one on the desktop: widgets place clock analog 400 200  → its id
        function place(type: string, style: string, x: int, y: int): string { return Widgets.add(type, x, y, style) }
        function remove(id: string): void { Widgets.remove(id) }
        // open it on a category: time weather music system work you connect
        function gallery(category: string): void { Ui.galleryCat = category; Ui.widgetGallery = true }
    }
    IpcHandler {
        target: "notifications"
        // qs -p ~/NullRoot-Shell ipc call notifications toggle   (the notification panel)
        function toggle(): void { Ui.toggle("notifs") }
        function dnd(): void { Notifs.setDnd(!Notifs.dnd) }
        function clear(): void { Notifs.clearAll() }
        // one app's notifications, and quieting one app: snooze <app> <minutes | tomorrow>
        function clearApp(app: string): void { for (const n of Notifs.list.slice()) if ((n.appName || "Other") === app) n.dismiss() }
        function snooze(app: string, how: string): void { Notifs.snooze(app, how) }
        function unsnooze(app: string): void { Notifs.unsnooze(app) }
    }
}

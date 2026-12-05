//@ pragma UseQApplication
//@ pragma IconTheme breeze-dark
import QtQuick
import Quickshell
import Quickshell.Io
import "bar"
import "wallpaper"
import "launcher"
import "cc"
import "notifications"
import "osd"
import "lock"
import "session"
import "widgets"
import "settings"
import "services"

ShellRoot {
    Component.onCompleted: { ColorGen.init(); Notifs.init(); HyprOpts.refresh() }

    Variants { model: Quickshell.screens; WallpaperLayer {} }
    Variants { model: Quickshell.screens; Desktop {} }
    Variants { model: Quickshell.screens; Bar {} }

    Switcher {}
    Launcher {}
    ControlCenter {}
    NotifCenter {}
    Popups {}
    Osd {}
    Session {}
    Lock {}
    SettingsWindow {}

    // ── IPC: qs -p ~/NullRoot-Shell ipc call <target> <function> ──
    IpcHandler {
        target: "launcher"
        function toggle(): void { Ui.toggle("launcher") }
    }
    IpcHandler {
        target: "wallpaper"
        function toggle(): void { Ui.toggle("wallpaper") }
        function random(): void { Wallpapers.random() }
        function set(path: string): void { Wallpapers.set(path) }
    }
    IpcHandler {
        target: "controlcenter"
        function toggle(): void { Ui.toggle("cc") }
        // qs -p ~/NullRoot-Shell ipc call controlcenter page wifi   (main | wifi | bluetooth)
        function page(name: string): void { Ui.ccPage = name; Ui.open("cc") }
    }
    IpcHandler {
        target: "session"
        function toggle(): void { Ui.toggle("session") }
    }
    IpcHandler {
        target: "lock"
        function lock(): void { LockState.lock() }
    }
    IpcHandler {
        target: "brightness"
        function up(): void { Brightness.step(0.05) }
        function down(): void { Brightness.step(-0.05) }
        function set(percent: int): void { Brightness.set(percent / 100) }
    }
    IpcHandler {
        target: "bar"
        // qs -p ~/NullRoot-Shell ipc call bar style strip   (or islands)
        function style(name: string): void { Settings.setBarStyle(name) }
    }
    IpcHandler {
        target: "settings"
        // qs -p ~/NullRoot-Shell ipc call settings toggle
        function toggle(): void { Ui.settingsOpen = !Ui.settingsOpen }
        function open(page: string): void { Ui.openSettings(page) }
    }
    IpcHandler {
        target: "theme"
        // re-make the palette (shell, kitty, Hyprland borders, starship, zsh)
        function reload(): void { ColorGen.generate() }
    }
    IpcHandler {
        target: "plugins"
        // qs -p ~/NullRoot-Shell ipc call plugins reload | list | enable <id> | disable <id>
        function reload(): void { Plugins.reload() }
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
    }
    IpcHandler {
        target: "notifications"
        // qs -p ~/NullRoot-Shell ipc call notifications toggle   (the notification panel)
        function toggle(): void { Ui.toggle("notifs") }
        function dnd(): void { Notifs.setDnd(!Notifs.dnd) }
        function clear(): void { Notifs.clearAll() }
    }
}

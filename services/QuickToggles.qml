pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../config"

// The round quick toggles in the control centre: which ones you see and in
// what order (Config.o.ccToggles). Edit them in the control centre (pencil)
// or in Settings → Control centre.
Singleton {
    id: root
    readonly property var all: [
        { id: "silent",     name: "Silent",      icon: "do_not_disturb_on" },
        { id: "mic",        name: "Mic",         icon: "mic" },
        { id: "dark",       name: "Dark mode",   icon: "dark_mode" },
        { id: "nightlight", name: "Night light", icon: "nightlight" },
        { id: "caffeine",   name: "Caffeine",    icon: "coffee" },
        { id: "screenshot", name: "Screenshot",  icon: "screenshot_region" },
        { id: "record",     name: "Record",      icon: "screen_record" },
        { id: "clipboard",  name: "Clipboard",   icon: "content_paste" },
        { id: "overview",   name: "Overview",    icon: "view_cozy" },
        { id: "widgets",    name: "Widgets",     icon: "widgets" },
        { id: "mixer",      name: "Mixer",       icon: "tune" },
        { id: "speedtest",  name: "Speed test",  icon: "speed" },
        { id: "wallpaper",  name: "Wallpaper",   icon: "wallpaper" },
        { id: "lock",       name: "Lock",        icon: "lock" },
        { id: "momo",       name: "Momo",        icon: "pets" },
        { id: "phones",     name: "Phones",      icon: "phonelink_ring" },
        { id: "devmode",    name: "Developer",   icon: "code" },
        { id: "android",    name: "Android",     icon: "adb" },
        { id: "ports",      name: "Ports",       icon: "lan" }
    ]
    readonly property var defaults: ["silent", "mic", "dark", "nightlight", "caffeine", "screenshot", "record", "clipboard", "overview", "widgets", "momo", "phones", "devmode", "android", "ports"]
    readonly property var order: (Config.o.ccToggles ?? defaults).filter(id => all.some(t => t.id === id))
    readonly property var hidden: all.filter(t => !order.includes(t.id))
    function info(id) { return all.find(t => t.id === id) ?? { id: id, name: id, icon: "help" } }

    function save(list) { Config.set("ccToggles", list) }
    function add(id) { if (!order.includes(id)) save(order.concat([id])) }
    function remove(id) { save(order.filter(i => i !== id)) }
    function setShown(id, on) { on ? add(id) : remove(id) }
    function move(id, to) {
        const list = order.filter(i => i !== id)
        list.splice(Math.max(0, Math.min(list.length, to)), 0, id)
        save(list)
    }
    function reset() { save(defaults) }

    // live look of each toggle
    readonly property var mic: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [root.mic] }
    function icon(id) {
        switch (id) {
        case "silent": return Notifs.dnd ? "do_not_disturb_on" : "notifications"
        case "mic": return (mic?.audio?.muted ?? false) ? "mic_off" : "mic"
        case "dark": return Config.o.darkMode ? "dark_mode" : "light_mode"
        case "record": return Capture.recording ? "stop_circle" : "screen_record"
        }
        return info(id).icon
    }
    function label(id) {
        switch (id) {
        case "dark": return Config.o.darkMode ? "Dark" : "Light"
        case "record": return Capture.recording ? Capture.clock(Capture.elapsed) : "Record"
        case "phones": return Phones.main && Phones.main.battery >= 0 ? Phones.main.battery + "%" : "Phones"
        case "devmode": return Modes.dev ? "Developer" : "Normal"
        case "ports": return Ports.dev.length === 1 ? Ports.dev[0].label + " · " + Ports.dev[0].port : Ports.dev.length > 1 ? Ports.dev.length + " servers" : "Ports"
        case "android": return Android.online.length === 1 ? Android.online[0].name : Android.online.length > 1 ? Android.online.length + " devices" : "Android"
        }
        return info(id).name
    }
    function active(id) {
        switch (id) {
        case "silent": return Notifs.dnd
        case "mic": return !(mic?.audio?.muted ?? true)
        case "dark": return Config.o.darkMode
        case "nightlight": return NightLight.active
        case "caffeine": return Idle.caffeine
        case "record": return Capture.recording
        case "widgets": return Ui.widgetEdit
        case "momo": return Config.o.momoEnabled
        case "phones": return Phones.connected.length > 0
        case "devmode": return Modes.dev
        case "android": return Android.online.length > 0
        case "ports": return Ports.dev.length > 0
        }
        return false
    }
    function run(id) {
        switch (id) {
        case "silent": Notifs.setDnd(!Notifs.dnd); break
        case "mic": if (mic?.audio) mic.audio.muted = !mic.audio.muted; break
        case "dark": Config.set("darkMode", !Config.o.darkMode); break
        case "nightlight": NightLight.toggle(); break
        case "caffeine": Idle.toggleCaffeine(); break
        case "screenshot": Ui.open("capture"); break
        case "record": Capture.recording ? Capture.stop() : Capture.record("screen"); break
        case "clipboard": Ui.open("clipboard"); break
        case "overview": Ui.open("overview"); break
        case "widgets": Ui.close(); Ui.widgetEdit = true; break
        case "mixer": Ui.ccPage = "sound"; break
        case "speedtest": Ui.ccPage = "speedtest"; break
        case "phones": Ui.ccPage = "phones"; break
        case "wallpaper": Ui.open("wallpaper"); break
        case "lock": Ui.close(); LockState.lock(); break
        case "momo": Config.set("momoEnabled", !Config.o.momoEnabled); break
        case "devmode": Modes.toggle(); break
        case "android": Ui.ccPage = "android"; break
        case "ports": Ui.ccPage = "ports"; break
        }
    }
}

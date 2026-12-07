pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.Mpris
import "../config"

// Sound: output and input devices, and every app playing or recording,
// straight from PipeWire. WirePlumber remembers each app's volume itself,
// so an app comes back at the level you left it.
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    // our own level meters show up in PipeWire as tiny capture streams: skip them
    function ours(n) { return prop(n, "application.name").startsWith("Quickshell") || prop(n, "media.name") === "Peak detect" }
    // only which nodes exist; their details are read in resort(), never in a
    // binding (tracking a node changes its details, which would loop)
    readonly property var current: Pipewire.nodes.values.filter(n => n.audio)

    // The lists below only change when a device or app comes or goes, so the
    // sliders showing them aren't rebuilt for nothing.
    property var all: []
    property var sinks: []
    property var sources: []
    property var players: []          // apps playing sound
    property var recorders: []        // apps using the microphone
    onCurrentChanged: resort()
    function resort() {
        const sig = l => l.map(n => n.id).join(",")
        const now = current.filter(n => !ours(n))
        if (sig(now) === sig(all) && sinks.length + sources.length + players.length + recorders.length === all.length) return
        const pick = (old, nw) => sig(old) === sig(nw) ? old : nw
        all = pick(all, now)
        sinks = pick(sinks, now.filter(n => !n.isStream && (kind(n) === "Audio/Sink" || (kind(n) === "" && n.isSink))))
        sources = pick(sources, now.filter(n => !n.isStream && kind(n) === "Audio/Source" && !(n.name ?? "").endsWith(".monitor")))
        players = pick(players, now.filter(n => n.isStream && kind(n).startsWith("Stream/Output")))
        recorders = pick(recorders, now.filter(n => n.isStream && kind(n).startsWith("Stream/Input")))
    }
    // media.class arrives a moment after a node appears: sort again then
    Timer { interval: 800; running: true; repeat: true; onTriggered: root.resort() }

    function kind(n) { return n?.properties?.["media.class"] ?? "" }

    // Keeps volumes and mute up to date for everything listed above.
    PwObjectTracker { objects: root.all }

    function setDefaultSink(n) { Pipewire.preferredDefaultAudioSink = n }
    function setDefaultSource(n) { Pipewire.preferredDefaultAudioSource = n }
    // Volume boost: the output may go past 100% (software gain, up to 150%) for
    // quiet earphones or laptop speakers. Apps and the microphone stay at 100% at most.
    readonly property real maxVolume: Config.o.volumeBoost ? 1.5 : 1
    function limit(n) { return n && n === sink ? maxVolume : 1 }
    function setVolume(n, v) { if (n?.audio) { n.audio.muted = false; n.audio.volume = Math.max(0, Math.min(limit(n), v)) } }
    // turning it off brings the volume back down to 100%. Only here, when you switch it:
    // while the config file reloads the option reads "off" for a moment, and a clamp
    // that followed it would drop a boosted volume each time any setting is saved
    function setBoost(on) {
        Config.set("volumeBoost", on)
        if (!on && sink?.audio && sink.audio.volume > 1) sink.audio.volume = 1
    }
    onMaxVolumeChanged: writeLimit()
    // the volume keys (system/hyprland/keys.lua) read the limit from this file
    function writeLimit() {
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$HOME/.cache/nullroot\" && echo \"$1\" > \"$HOME/.cache/nullroot/volume-max\"", "sh", String(maxVolume)])
    }
    Component.onCompleted: writeLimit()
    function toggleMute(n) { if (n?.audio) n.audio.muted = !n.audio.muted }

    // Send one app to a different output (headphones, HDMI…). WirePlumber
    // moves it and remembers the choice for that app.
    function moveTo(stream, target) {
        Quickshell.execDetached(["pw-metadata", String(stream.id), "target.object", target.name])
    }

    // ── nice names and icons ──
    function prop(n, k) { return n?.properties?.[k] ?? "" }
    function appName(n) {
        return prop(n, "application.name") || n?.description || n?.nickname || n?.name || "App"
    }
    function appIcon(n) {
        const bin = prop(n, "application.process.binary")
        const name = appName(n)
        // e.g. Brave's process is "brave" but its launcher is brave-origin.desktop
        const e = DesktopEntries.heuristicLookup(bin) ?? DesktopEntries.heuristicLookup(name)
               ?? DesktopEntries.applications.values.find(d => {
                      const id = (d.id ?? "").toLowerCase(), x = (d.execString ?? "").toLowerCase()
                      return (bin && (id.startsWith(bin) || x.split(" ")[0].endsWith(bin) || x.split(" ")[0].includes("/" + bin) || x.startsWith(bin)))
                          || id.startsWith(name.toLowerCase())
                  })
        return e?.icon || prop(n, "application.icon-name") || bin
    }
    // What the app is playing: the media player's track or video title when
    // the app is also a media player (browsers, Spotify, mpv…), else the
    // stream's own name ("Playback" etc. are skipped).
    function appDetail(n) {
        const bin = prop(n, "application.process.binary").toLowerCase()
        const name = appName(n).toLowerCase()
        const p = Mpris.players.values.find(p => {
            const id = (p.identity ?? "").toLowerCase(), de = (p.desktopEntry ?? "").toLowerCase()
            return (bin && (de.includes(bin) || id.includes(bin))) || (name && (id.includes(name) || de.includes(name)))
        })
        if (p?.trackTitle) return p.trackArtist ? p.trackTitle + " · " + p.trackArtist : p.trackTitle
        const m = prop(n, "media.name")
        return ["Playback", "playback", "Audio", "audio-volume-change", "AudioStream", "audio stream", ""].includes(m) ? "" : m
    }
    function deviceName(n) { return n?.description || n?.nickname || n?.name || "Unknown" }
    function deviceIcon(n, input) {
        const s = (deviceName(n) + " " + (n?.name ?? "")).toLowerCase()
        if (s.includes("bluez") || s.includes("bluetooth")) return "headphones"
        if (s.includes("hdmi") || s.includes("displayport")) return "tv"
        if (s.includes("headphone") || s.includes("headset")) return "headphones"
        if (s.includes("usb")) return input ? "mic_external_on" : "speaker"
        return input ? "mic" : "laptop_chromebook"
    }
}

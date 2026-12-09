import QtQuick
import QtMultimedia
import Quickshell.Hyprland
import Quickshell
import Quickshell.Wayland
import "../../services"
import "../../config"

// Draws the wallpaper on the background layer. Two images cross-fade with a
// slight settle-in zoom whenever Wallpapers.current changes.
PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "nullroot-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    // the theme colour, the same one Hyprland shows before the shell starts, so login is
    // one calm colour and then the wallpaper fading in (never a black flash)
    color: Theme.surface

    readonly property string target: "file://" + Wallpapers.still
    property Image front: imgA
    property Image back: imgB

    onTargetChanged: {
        if (front.source.toString() === target) return
        fade.stop()
        back.opacity = 0
        back.scale = 1.06
        back.z = 1; front.z = 0
        back.source = target
        if (back.status === Image.Ready) fade.start()
    }

    function settle(img) {
        if (img === back && img.status === Image.Ready && img.opacity === 0) fade.start()
    }

    Image {
        id: imgA
        anchors.fill: parent
        source: win.target
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        // the first wallpaper fades in (at login: over Hyprland's background colour)
        opacity: 0
        property bool shown: false
        onStatusChanged: {
            if (status === Image.Ready && !shown) { shown = true; firstIn.start() }
            win.settle(imgA)
        }
        NumberAnimation on opacity { id: firstIn; running: false; to: 1; duration: 450; easing.type: Easing.OutCubic }
    }
    Image {
        id: imgB
        anchors.fill: parent
        opacity: 0
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        onStatusChanged: win.settle(imgB)
    }

    ParallelAnimation {
        id: fade
        NumberAnimation { target: win.back; property: "opacity"; to: 1; duration: 650; easing.type: Easing.OutCubic }
        NumberAnimation { target: win.back; property: "scale"; to: 1; duration: 1100; easing.type: Easing.OutQuint }
        onFinished: {
            const old = win.front
            win.front = win.back
            win.back = old
            old.opacity = 0
            old.source = ""
        }
    }

    // ── live wallpaper: a muted looping video over the still frame. Paused
    //    while something is fullscreen on this screen, so games get the GPU ──
    readonly property bool busy: {
        const m = Hyprland.monitors.values.find(x => x.name === win.screen?.name)
        const ws = m?.activeWorkspace
        return (ws?.toplevels?.values ?? []).some(t => t.lastIpcObject?.fullscreen > 0) || (ws?.hasFullscreen ?? false)
    }
    Video {
        id: vid
        anchors.fill: parent
        z: 5
        source: Wallpapers.live && !Modes.light ? "file://" + Wallpapers.current : ""
        fillMode: VideoOutput.PreserveAspectCrop
        loops: MediaPlayer.Infinite
        muted: true
        autoPlay: true
        opacity: Wallpapers.live && !Modes.light && playbackState === MediaPlayer.PlayingState && position > 0 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        onSourceChanged: if (source.toString() !== "") play()
    }
    onBusyChanged: if (Wallpapers.live) { busy ? vid.pause() : vid.play() }
}

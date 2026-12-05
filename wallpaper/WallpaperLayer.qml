import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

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
    color: "black"

    readonly property string target: "file://" + Wallpapers.current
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
        onStatusChanged: win.settle(imgA)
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
}

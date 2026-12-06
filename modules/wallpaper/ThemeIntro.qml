import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// Picking a theme plays a short intro: its wallpaper opens as a circle from
// the middle of the screen, the name and icon rise in, then it all fades out
// to the real desktop. About 1.8 s; click or Esc to skip.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-theme-intro"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: false

    property var theme: null
    property real reveal: 0       // 0 → 1: the circle opens
    property real words: 0        // 0 → 1: name rises in
    property real out: 1          // 1 → 0: everything fades

    Connections {
        target: Themes
        function onApplied(t) { win.theme = t; play.restart() }
    }

    SequentialAnimation {
        id: play
        ScriptAction { script: { win.reveal = 0; win.words = 0; win.out = 1; win.visible = true; root.forceActiveFocus() } }
        ParallelAnimation {
            NumberAnimation { target: win; property: "reveal"; to: 1; duration: Theme.dur(900); easing.type: Easing.InOutCubic }
            SequentialAnimation {
                PauseAnimation { duration: Theme.dur(250) }
                NumberAnimation { target: win; property: "words"; to: 1; duration: Theme.dur(600); easing.type: Easing.OutBack; easing.overshoot: 1.4 }
            }
        }
        PauseAnimation { duration: Theme.dur(500) }
        NumberAnimation { target: win; property: "out"; to: 0; duration: Theme.dur(450); easing.type: Easing.InCubic }
        ScriptAction { script: win.visible = false }
    }
    function skip() { play.stop(); win.visible = false }

    Item {
        id: root
        anchors.fill: parent
        opacity: win.out
        focus: true
        Keys.onEscapePressed: win.skip()
        MouseArea { anchors.fill: parent; onClicked: win.skip() }

        Rectangle { anchors.fill: parent; color: "black"; opacity: 0.55 * (1 - win.reveal) }

        // the new wallpaper, seen through a circle that grows past the corners
        Image {
            id: pic
            anchors.fill: parent
            source: win.theme ? "file://" + Wallpapers.stillOf(Themes.wall(win.theme.id)) : ""
            fillMode: Image.PreserveAspectCrop
            scale: 1.15 - 0.15 * win.reveal
            asynchronous: true
            visible: false
        }
        Item {
            id: hole
            anchors.fill: parent
            visible: false
            layer.enabled: true
            Rectangle {
                readonly property real full: Math.hypot(root.width, root.height)
                width: 40 + (full - 40) * win.reveal
                height: width
                radius: width / 2
                anchors.centerIn: parent
                color: "white"
            }
        }
        MultiEffect {
            anchors.fill: parent
            source: pic
            maskEnabled: true
            maskSource: hole
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.2
        }

        Column {
            anchors.centerIn: parent
            spacing: 10
            opacity: win.words
            transform: Translate { y: (1 - win.words) * 40 }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 84; height: 84; radius: 42
                color: Theme.withAlpha("black", 0.35)
                MaterialIcon { anchors.centerIn: parent; text: win.theme?.icon ?? "palette"; fill: 1; font.pixelSize: 42; color: "white" }
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: win.theme?.name ?? ""
                font.pixelSize: 52; font.weight: Font.Black
                color: "white"
                style: Text.Raised; styleColor: Theme.withAlpha("black", 0.4)
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: win.theme?.desc ?? ""
                font.pixelSize: 16
                color: Theme.withAlpha("white", 0.85)
            }
        }
    }
}

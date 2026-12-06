import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// After a screenshot: a card in the corner with the picture and what to do
// with it. It's already in the clipboard. Leaves after 10 s (not while hovered).
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-shot"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; right: true }
    margins { bottom: 18; right: 18 }
    implicitWidth: 340
    implicitHeight: card.height + 10
    color: "transparent"
    visible: open || card.x < implicitWidth

    property bool open: false
    property string file: ""
    property string phone: ""
    Connections {
        target: Capture
        function onShotTickChanged() {
            win.file = Capture.lastShot; win.open = true; life.restart()
            phoneCheck.running = true
        }
    }
    Timer { id: life; interval: 10000; running: win.open && !hover.hovered; onTriggered: win.open = false }
    Process {
        id: phoneCheck
        command: ["sh", "-c", "kdeconnect-cli -a --id-only 2>/dev/null | head -1"]
        stdout: StdioCollector { onStreamFinished: win.phone = text.trim() }
    }
    function done() { win.open = false }

    Rectangle {
        id: card
        width: 330
        height: col.implicitHeight + 20
        x: win.open ? 5 : win.implicitWidth + 20
        Behavior on x { NumberAnimation { duration: Theme.dur(win.open ? 520 : 260); easing.type: win.open ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.2 } }
        radius: Theme.r(24)
        color: Theme.surfaceContainerHigh
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        HoverHandler { id: hover }

        Column {
            id: col
            x: 10; y: 10
            width: parent.width - 20
            spacing: 8
            Rectangle {
                width: parent.width
                height: Math.min(200, Math.max(80, pic.implicitHeight * width / Math.max(1, pic.implicitWidth)))
                radius: Theme.r(16)
                color: Theme.surfaceContainerHighest
                clip: true
                Image {
                    id: pic
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectFit
                    source: win.file ? "file://" + win.file : ""
                    cache: false
                    asynchronous: true
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Qt.openUrlExternally("file://" + win.file); win.done() } }
                // time left
                WavyProgress {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
                    wavy: false; thickness: 3; stopDot: false
                    color: Theme.primary
                    trackColor: Theme.withAlpha(Theme.surface, 0.5)
                    value: 1
                    NumberAnimation on value { id: drain; running: win.open && !hover.hovered; from: 1; to: 0; duration: 10000 }
                    Connections { target: life; function onRunningChanged() { if (life.running && !hover.hovered) drain.restart() } }
                }
            }
            Row {
                spacing: 6
                StyledText { text: "Copied"; font.pixelSize: 13; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                StyledText { text: win.file.split("/").pop(); font.pixelSize: 11; color: Theme.colOnSurfaceVariant; width: 220; elide: Text.ElideMiddle; anchors.verticalCenter: parent.verticalCenter }
            }
            Flow {
                width: parent.width
                spacing: 6
                Chip {
                    visible: Capture.canEdit; size: 32; icon: "edit"; text: "Edit"; filled: true
                    onClicked: { Quickshell.execDetached(["satty", "--filename", win.file, "--output-filename", win.file, "--copy-command", "wl-copy", "--early-exit"]); win.done() }
                }
                Chip { size: 32; icon: "content_copy"; text: "Copy"
                    onClicked: { Quickshell.execDetached(["sh", "-c", "wl-copy --type image/png < \"$1\"", "sh", win.file]); text = "Copied" } }
                Chip { size: 32; icon: "folder_open"; text: "Folder"
                    onClicked: { Quickshell.execDetached([Quickshell.shellDir + "/scripts/nr-open", "files", win.file.substring(0, win.file.lastIndexOf("/"))]); win.done() } }
                Chip { visible: win.phone !== ""; size: 32; icon: "smartphone"; text: "Phone"
                    onClicked: { Quickshell.execDetached(["kdeconnect-cli", "-d", win.phone, "--share", win.file]); text = "Sent" } }
                IconButton { size: 32; icon: "delete"
                    onClicked: { Quickshell.execDetached(["rm", "-f", win.file]); win.done() } }
            }
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../../config"
import "../../components"
import "../../services"

// A small titlebar over the focused floating window: icon, title, and
// minimize / maximize / tile / close. Sits just above the window, or inside
// its top edge when there's no room. Only the pill takes clicks.
Variants {
    model: Quickshell.screens
    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        readonly property var mon: Hyprland.monitorFor(modelData)
        readonly property var w: Wins.activeIpc
        // NullRoot's own windows (Settings…) have their own controls
        readonly property bool here: Wins.activeFloating && Config.o.floatBar && (w.monitor === mon?.id) && w.class !== "org.quickshell"
        visible: here || pill.opacity > 0
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "nullroot-floatbar"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        mask: Region { item: pill }

        // window box in this screen's coordinates
        readonly property real sx: mon?.lastIpcObject?.x ?? 0
        readonly property real sy: mon?.lastIpcObject?.y ?? 0
        readonly property real wx: (w.at?.[0] ?? 0) - sx
        readonly property real wy: (w.at?.[1] ?? 0) - sy
        readonly property real ww: w.size?.[0] ?? 0

        Rectangle {
            id: pill
            readonly property bool inside: win.wy - height - 8 < Theme.barHeight + 4
            width: Math.min(Math.max(220, row.implicitWidth + 20), Math.max(220, win.ww))
            height: 34
            radius: 17
            x: Math.max(4, Math.min(win.width - width - 4, win.wx + (win.ww - width) / 2))
            y: inside ? win.wy + 6 : win.wy - height - 6
            color: Theme.surfaceContainerHigh
            border.width: 1
            border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
            opacity: win.here ? 1 : 0
            scale: win.here ? 1 : 0.85
            Behavior on opacity { NumberAnimation { duration: Theme.dur(160) } }
            Behavior on scale { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutBack } }

            Row {
                id: row
                anchors { left: parent.left; leftMargin: 10; right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                spacing: 8
                IconImage {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 18
                    source: Quickshell.iconPath(DesktopEntries.heuristicLookup(win.w.class ?? "")?.icon ?? "", "application-x-executable")
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: pill.width - 18 - 8 - btns.width - 30
                    text: win.w.title ?? ""
                    elide: Text.ElideRight
                    font.pixelSize: 12; font.weight: Font.Medium
                }
                Row {
                    id: btns
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0
                    IconButton { size: 28; icon: "minimize"; onClicked: Wins.minimize(null) }
                    IconButton { size: 28; icon: "crop_square"; onClicked: Wins.maximize(null) }
                    IconButton { size: 28; icon: "grid_view"; onClicked: Wins.tile(null) }
                    IconButton { size: 28; icon: "close"; onClicked: Wins.close(null) }
                }
            }
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../config"
import "../services"

// A panel that opens from a bar island (the calendar, the updates list).
// It covers the island's screen with an invisible click-away catcher and takes
// the keyboard, so Esc or a click anywhere else closes it, the same way the
// control centre works. (Hyprland's focus grab, which PopupWindow relied on,
// no longer reports these clicks, so the popups stayed open.)
//
//   BarPopup { id: pop; anchorItem: root; cardWidth: 340; cardHeight: …; Rectangle { anchors.fill: parent } }
//   pop.open = !pop.open
PanelWindow {
    id: win
    required property Item anchorItem
    property bool open: false
    property real cardWidth: 340
    property real cardHeight: 200
    default property alias content: card.data

    screen: anchorItem.QsWindow.window?.screen ?? null
    visible: spring.shown
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-barpopup"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // counted in Ui.barPopups, so the notch doesn't fold away under an open popup
    onOpenChanged: Ui.barPopups = Math.max(0, Ui.barPopups + (open ? 1 : -1))
    Component.onDestruction: if (open) Ui.barPopups = Math.max(0, Ui.barPopups - 1)

    // what it hangs from went away (the notch hid for a fullscreen app or the lock
    // screen, or the island itself is gone): close with it
    readonly property bool anchorShown: anchorItem.visible && (anchorItem.QsWindow.window?.visible ?? false)
    onAnchorShownChanged: if (!anchorShown) open = false

    // another panel (launcher, control centre, …) took over
    Connections {
        target: Ui
        function onPanelChanged() { if (Ui.panel !== "") win.open = false }
    }

    Springy {
        id: spring
        open: win.open
        onOpenChanged: if (open) { win.place(); card.forceActiveFocus() }
    }

    // where the island is on this screen. Its window sits on the bar's edge and is
    // centred along it (the full-width bar, or the notch hanging in the middle)
    property point at: Qt.point(0, 0)
    function place() {
        const it = win.anchorItem
        const bw = it.QsWindow.window
        if (!bw) return
        const p = it.mapToItem(null, 0, 0)
        const pos = Theme.barPosition
        const ox = pos === "right" ? win.width - bw.width : pos === "left" ? 0 : (win.width - bw.width) / 2
        const oy = pos === "bottom" ? win.height - bw.height : pos === "top" ? 0 : (win.height - bw.height) / 2
        win.at = Qt.point(ox + p.x, oy + p.y)
    }
    onWidthChanged: if (open) place()
    onHeightChanged: if (open) place()

    // click-away catcher
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: win.open = false
    }

    Item {
        id: card
        readonly property string pos: Theme.barPosition
        readonly property real iw: win.anchorItem.width
        readonly property real ih: win.anchorItem.height
        width: win.cardWidth
        height: win.cardHeight
        x: Math.max(8, Math.min(win.width - width - 8,
             pos === "left" ? win.at.x + iw + 8 : pos === "right" ? win.at.x - width - 8 : win.at.x + iw / 2 - width / 2))
        y: Math.max(8, Math.min(win.height - height - 8,
             pos === "top" ? win.at.y + ih + 10 : pos === "bottom" ? win.at.y - height - 10 : win.at.y))
        transformOrigin: pos === "bottom" ? Item.Bottom : pos === "left" ? Item.Left : pos === "right" ? Item.Right : Item.Top
        scale: 0.9 + 0.1 * spring.value
        opacity: Math.min(1, spring.value * 1.4)
        focus: true
        Keys.onEscapePressed: win.open = false

        // clicks inside the card don't reach the catcher
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    }
}

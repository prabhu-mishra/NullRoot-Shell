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

    // where the island is on this screen; the bar window sits at its screen edge
    property point at: Qt.point(0, 0)
    function place() {
        const it = win.anchorItem
        const bw = it.QsWindow.window
        if (!bw) return
        const p = it.mapToItem(null, 0, 0)
        const ox = Theme.barPosition === "right" ? win.width - bw.width : 0
        const oy = Theme.barPosition === "bottom" ? win.height - bw.height : 0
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

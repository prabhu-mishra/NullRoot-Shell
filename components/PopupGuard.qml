import QtQuick
import Quickshell
import Quickshell.Wayland
import "../config"
import "../services"

// The rule for everything that opens from the bar: Esc or a click anywhere else
// closes it. BarPopup does that by itself; this does it for plugins that open a
// plain PopupWindow, which would stay open (Hyprland's focus grab doesn't report
// those clicks any more). While one is open an invisible catcher covers the screen
// beneath it, and the notch stays open.
//
//   Loader { id: part; … PopupGuard { target: part.item } }
//
// Only popups opened by a click (or that ask for the focus) count: a hover tip
// is left alone.
Scope {
    id: root
    property var target: null               // the plugin's bar part

    property var popups: []
    onTargetChanged: { clicked = false; popups = target ? find(target, 0, []) : [] }

    // the PopupWindows declared anywhere in the part
    function find(o, depth, out) {
        if (!o || depth > 12) return out
        if ("anchor" in o && "contentItem" in o) { out.push(o); return out }
        for (const c of Array.from(o.data ?? [])) find(c, depth + 1, out)
        return out
    }

    property bool clicked: false            // what's showing came from a click
    property bool closing: false
    readonly property bool showing: popups.some(p => p.visible)
    readonly property bool active: showing && (clicked || popups.some(p => p.visible && p.grabFocus === true))
    onShowingChanged: if (!showing) clicked = false
    onActiveChanged: Ui.barPopups = Math.max(0, Ui.barPopups + (active ? 1 : -1))
    Component.onDestruction: if (active) Ui.barPopups = Math.max(0, Ui.barPopups - 1)

    Connections {
        target: root.target
        ignoreUnknownSignals: true
        // after the plugin's own handler
        function onClicked() { if (!root.closing) Qt.callLater(root.look) }
    }
    function look() {
        if (root.target) root.popups = find(root.target, 0, [])     // some are made on the first click
        root.clicked = root.showing
    }

    function close() {
        if (!showing) return
        closing = true
        // the way a second click on the icon does, so the plugin knows it's closed
        if (clicked) target.clicked({ button: Qt.LeftButton, buttons: Qt.LeftButton, modifiers: 0, x: 0, y: 0, accepted: true })
        for (const p of popups) if (p.visible) p.visible = false
        closing = false
    }

    // another panel (launcher, control centre, …) took over
    Connections {
        target: Ui
        function onPanelChanged() { if (Ui.panel !== "" && root.active) root.close() }
    }

    LazyLoader {
        active: root.active
        PanelWindow {
            screen: root.target?.QsWindow.window?.screen ?? null
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "nullroot-popupguard"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                focus: true
                Keys.onEscapePressed: root.close()
                onClicked: root.close()
            }
        }
    }
}

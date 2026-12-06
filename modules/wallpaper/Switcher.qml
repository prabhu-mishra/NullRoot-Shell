import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import "../../config"
import "../../components"
import "../../services"

// Bottom dock wallpaper switcher in the style of an M3 multi-browse carousel:
// the focused card is wide, neighbours are narrow crops.
//   ←/→ or h/l  move      Enter/Space  apply + close
//   r           random    Esc          close
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? Quickshell.screens[0]

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-wallswitch"
    WlrLayershell.keyboardFocus: Wallpapers.switcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    Springy { id: spring; open: Ui.panel === "wallpaper" }
    readonly property real progress: spring.value
    visible: spring.shown

    readonly property int cardWide: 300
    readonly property int cardNarrow: 90

    // Endless loop: the list is the real folder repeated `laps` times and we
    // start in the middle lap, so there is never an edge in either direction.
    readonly property int realCount: Wallpapers.model.count
    readonly property int laps: realCount > 1 ? 1000 : 1
    readonly property int midLap: Math.floor(laps / 2) * realCount
    function wrap(i) { return realCount ? ((i % realCount) + realCount) % realCount : 0 }
    function pathAt(i) { return Wallpapers.model.get(wrap(i), "filePath") ?? "" }

    Connections {
        target: Wallpapers
        function onSwitcherOpenChanged() {
            if (!Wallpapers.switcherOpen) return
            list.currentIndex = win.midLap + Wallpapers.indexOfCurrent()
            list.positionViewAtIndex(list.currentIndex, ListView.Center)
            dock.forceActiveFocus()
        }
    }

    function close() { Ui.close() }
    function move(d) {
        if (realCount === 0) return
        let next = list.currentIndex + d
        // practically unreachable (500 laps away), but re-center silently if hit
        if (next < realCount || next >= list.count - realCount) {
            list.currentIndex = midLap + wrap(list.currentIndex)
            list.positionViewAtIndex(list.currentIndex, ListView.Center)
            next = list.currentIndex + d
        }
        list.currentIndex = next
    }
    // jump to a wallpaper by real index along the shortest way round
    function goTo(real) {
        let delta = real - wrap(list.currentIndex)
        if (delta > realCount / 2) delta -= realCount
        if (delta < -realCount / 2) delta += realCount
        move(delta)
    }
    function applySelected() {
        if (list.currentItem) Wallpapers.set(list.currentItem.filePath)
    }

    // Scrim
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.35 * Math.min(1, win.progress)
        MouseArea { anchors.fill: parent; onClicked: win.close() }
    }

    Rectangle {
        id: dock
        // just wide enough to center the first/last card, capped to screen
        width: Math.min(parent.width - 48,
                        win.realCount > 1 ? 1400 : win.cardWide + 20)
        height: 190
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - (height + 10 + (Theme.barPosition === "bottom" ? Theme.barHeight : 0)) * win.progress
        opacity: Math.min(1, win.progress * 1.5)
        scale: 0.94 + 0.06 * win.progress
        transformOrigin: Item.Bottom
        radius: Theme.r(24)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        focus: true

        MouseArea { anchors.fill: parent }   // swallow clicks so the scrim doesn't close

        Keys.onPressed: e => {
            switch (e.key) {
            case Qt.Key_Escape: win.close(); break
            case Qt.Key_Left: case Qt.Key_H: win.move(-1); break
            case Qt.Key_Right: case Qt.Key_L: win.move(1); break
            case Qt.Key_Home: win.goTo(0); break
            case Qt.Key_End: win.goTo(win.realCount - 1); break
            case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
                win.applySelected(); win.close(); break
            case Qt.Key_R: Wallpapers.random(); win.goTo(Wallpapers.indexOfCurrent()); break
            default: return
            }
            e.accepted = true
        }

        // ── Carousel ────────────────────────────────────────────
        ListView {
            id: list
            anchors { fill: parent; margins: 10 }
            orientation: ListView.Horizontal
            spacing: 6
            clip: true
            interactive: false
            model: win.realCount * win.laps
            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: width / 2 - win.cardWide / 2
            preferredHighlightEnd: width / 2 + win.cardWide / 2
            highlightMoveDuration: 320
            cacheBuffer: 1200

            delegate: Item {
                id: card
                required property int index
                readonly property string filePath: win.pathAt(index)
                readonly property bool selected: ListView.isCurrentItem
                readonly property bool applied: filePath === Wallpapers.current

                width: selected ? win.cardWide : win.cardNarrow
                height: list.height
                Behavior on width { NumberAnimation { duration: Theme.dur(320); easing.type: Easing.OutCubic } }

                ClippingRectangle {
                    anchors.fill: parent
                    radius: card.selected ? 16 : 12
                    color: Theme.surfaceContainerHighest
                    Behavior on radius { NumberAnimation { duration: Theme.dur(320) } }

                    Image {
                        anchors.fill: parent
                        source: { Wallpapers.framesTick; return "file://" + Wallpapers.stillOf(card.filePath) }
                        sourceSize.width: 640
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.dur(250) } }
                    }

                    // hover state layer
                    Rectangle {
                        anchors.fill: parent
                        color: "white"
                        opacity: cardMouse.containsMouse && !card.selected ? 0.10 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.durShort } }
                    }
                }

                // selection outline
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -2
                    radius: (card.selected ? 16 : 12) + 3
                    color: "transparent"
                    border.width: 2
                    border.color: Theme.primary
                    opacity: card.selected ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.durShort } }
                }

                // "applied" badge
                Rectangle {
                    anchors { top: parent.top; right: parent.right; margins: 8 }
                    width: 22; height: 22; radius: 11
                    color: Theme.primary
                    visible: card.applied
                    MaterialIcon { anchors.centerIn: parent; text: "check"; size: 15; color: Theme.colOnPrimary }
                }

                MouseArea {
                    id: cardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.selected ? Wallpapers.set(card.filePath) : (list.currentIndex = card.index)
                    onDoubleClicked: { Wallpapers.set(card.filePath); win.close() }
                }
            }

            WheelHandler {
                property real acc: 0
                onWheel: e => {
                    acc += (e.angleDelta.y !== 0 ? e.angleDelta.y : -e.angleDelta.x)
                    while (acc >= 120) { win.move(-1); acc -= 120 }
                    while (acc <= -120) { win.move(1); acc += 120 }
                }
            }

            StyledText {
                anchors.centerIn: parent
                visible: list.count === 0
                text: "No images in " + Wallpapers.directory
                color: Theme.colOnSurfaceVariant
            }
        }

    }
}

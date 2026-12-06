import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// M3 search-view launcher.
//   type to search · ↑/↓ or Tab select · Enter launch · Esc close
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
            ?? Quickshell.screens[0]

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-launcher"
    WlrLayershell.keyboardFocus: Apps.launcherOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    Springy { id: spring; open: Ui.panel === "launcher" }
    readonly property real progress: spring.value
    visible: spring.shown

    // A plugin trigger at the start ("!", "=", …) hands the search to that plugin
    readonly property var pluginResults: Plugins.query(search.text)
    // maths, units, currency, :emoji, ?web — else apps (+ a web search row)
    property int extrasTick: 0
    readonly property var extraResults: { extrasTick; return Extras.query(search.text) }
    property var results: pluginResults ?? extraResults
                          ?? (search.text.trim() ? Apps.query(search.text).concat([Extras.web(search.text.trim())]) : Apps.query(search.text))
    Connections {
        target: Extras
        function onRatesArrived() { win.extrasTick++ }
        function onEmojisArrived() { win.extrasTick++ }
    }
    readonly property int rowHeight: 56
    readonly property int maxRows: 7

    // Hover only selects after the mouse really moves, so a cursor resting
    // where the launcher opens doesn't steal the selection from the top result.
    property bool hoverArmed: false
    property var hoverOrigin: null
    function hoverAt(p, idx) {
        if (hoverArmed) { list.currentIndex = idx; return }
        if (!hoverOrigin) { hoverOrigin = p; return }
        if (Math.abs(p.x - hoverOrigin.x) + Math.abs(p.y - hoverOrigin.y) > 4) {
            hoverArmed = true
            list.currentIndex = idx
        }
    }

    Connections {
        target: Apps
        function onLauncherOpenChanged() {
            if (!Apps.launcherOpen) return
            search.text = ""
            list.currentIndex = 0
            hoverArmed = false
            hoverOrigin = null
            search.forceActiveFocus()
        }
    }

    // Scrim
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.35 * Math.min(1, win.progress)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: Math.min(parent.width - 48, 600)
        height: col.implicitHeight + 16
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.18 - (1 - win.progress) * 24
        opacity: Math.min(1, win.progress)
        scale: 0.9 + 0.1 * win.progress
        radius: Theme.r(28)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        Behavior on height { NumberAnimation { duration: Theme.dur(180); easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }   // don't let clicks reach the scrim

        Column {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
            spacing: 8

            // ── Search bar (M3 search field) ────────────────────
            Rectangle {
                width: parent.width
                height: 56
                radius: Theme.radiusFull
                color: Theme.surfaceContainerHigh

                MaterialIcon {
                    id: searchIcon
                    anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                    text: "search"
                    size: 24
                    color: Theme.colOnSurfaceVariant
                }

                TextInput {
                    id: search
                    anchors { left: searchIcon.right; right: clear.left; leftMargin: 14; rightMargin: 8
                              verticalCenter: parent.verticalCenter }
                    color: Theme.colOnSurface
                    selectionColor: Theme.primaryContainer
                    selectedTextColor: Theme.colOnPrimaryContainer
                    font.family: Theme.fontFamily
                    font.pixelSize: 17
                    clip: true
                    onTextChanged: list.currentIndex = 0

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !search.text
                        text: "Search apps   ·   = maths   ·   :emoji   ·   ?web   ·   10 km to mi"
                        color: Theme.colOnSurfaceVariant
                        font: search.font
                    }

                    Keys.onPressed: e => {
                        switch (e.key) {
                        case Qt.Key_Escape: Ui.close(); break
                        case Qt.Key_Down: case Qt.Key_Tab:
                            list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1); break
                        case Qt.Key_Up: case Qt.Key_Backtab:
                            list.currentIndex = Math.max(0, list.currentIndex - 1); break
                        case Qt.Key_PageDown:
                            list.currentIndex = Math.min(list.count - 1, list.currentIndex + win.maxRows); break
                        case Qt.Key_PageUp:
                            list.currentIndex = Math.max(0, list.currentIndex - win.maxRows); break
                        case Qt.Key_Return: case Qt.Key_Enter:
                            Apps.launch(win.results[list.currentIndex]); break
                        default: return
                        }
                        e.accepted = true
                    }
                }

                Pill {
                    id: clear
                    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    visible: search.text.length > 0
                    interactive: true
                    padding: 6
                    color: "transparent"
                    onClicked: { search.text = ""; search.forceActiveFocus() }
                    MaterialIcon { text: "close"; color: Theme.colOnSurfaceVariant }
                }
            }

            // ── Results ─────────────────────────────────────────
            ListView {
                id: list
                width: parent.width
                height: Math.min(count, win.maxRows) * win.rowHeight
                visible: count > 0
                clip: true
                model: win.results
                boundsBehavior: Flickable.StopAtBounds
                delegate: MouseArea {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool selected: ListView.isCurrentItem
                    width: list.width
                    height: win.rowHeight
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: m => win.hoverAt(mapToGlobal(m.x, m.y), index)

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.radiusLarge
                        color: Theme.secondaryContainer
                        opacity: row.selected ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.dur(120) } }
                    }
                    onClicked: Apps.launch(modelData)

                    Rectangle {
                        visible: !!(row.modelData._plugin || row.modelData._extra)
                        anchors.fill: icon
                        radius: Theme.radiusMedium
                        color: row.modelData.glyph ? "transparent" : Theme.primaryContainer
                        MaterialIcon { visible: !row.modelData.glyph; anchors.centerIn: parent; text: row.modelData.icon || "extension"; color: Theme.colOnPrimaryContainer }
                        Text { visible: !!row.modelData.glyph; anchors.centerIn: parent; text: row.modelData.glyph ?? ""; font.pixelSize: 28 }
                    }
                    AppIcon {
                        id: icon
                        opacity: row.modelData._plugin || row.modelData._extra ? 0 : 1
                        entry: row.modelData._plugin || row.modelData._extra ? null : row.modelData
                        size: 36
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    }
                    Column {
                        anchors { left: icon.right; leftMargin: 14; right: parent.right; rightMargin: 16
                                  verticalCenter: parent.verticalCenter }
                        spacing: 1
                        StyledText {
                            width: parent.width
                            text: row.modelData.name
                            font.pixelSize: 15
                            elide: Text.ElideRight
                            color: row.selected ? Theme.colOnSecondaryContainer : Theme.colOnSurface
                        }
                        StyledText {
                            width: parent.width
                            visible: text !== ""
                            text: row.modelData.comment || row.modelData.genericName || ""
                            font.pixelSize: 12
                            font.weight: Font.Normal
                            elide: Text.ElideRight
                            color: row.selected ? Theme.colOnSecondaryContainer : Theme.colOnSurfaceVariant
                            opacity: 0.85
                        }
                    }
                }
            }

            StyledText {
                visible: list.count === 0
                width: parent.width
                height: 48
                horizontalAlignment: Text.AlignHCenter
                text: win.pluginResults || win.extraResults ? (Extras.emojiLoading ? "Loading emoji…" : "Nothing here") : "No apps match “" + search.text + "”"
                color: Theme.colOnSurfaceVariant
                font.weight: Font.Normal
            }
        }
    }
}

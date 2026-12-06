import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// Clipboard history (Super+V). Type to search · ↑/↓ · Enter copies ·
// Delete removes · Ctrl+P pins · Esc closes.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-clipboard"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    Springy {
        id: spring
        open: Ui.panel === "clipboard"
        onOpenChanged: if (open) { search.text = ""; list.currentIndex = 0; search.forceActiveFocus() }
    }
    readonly property string q: search.text.trim().toLowerCase()
    readonly property var results: Clipboard.shown.filter(i => !q || i.text.toLowerCase().includes(q))
    property int thumbTick: 0
    Connections { target: Clipboard; function onThumbsReady() { win.thumbTick++ } }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.35 * Math.min(1, spring.value)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: Math.min(parent.width - 48, 620)
        height: Math.min(parent.height * 0.7, col.implicitHeight + 16)
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.16 - (1 - spring.value) * 24
        opacity: Math.min(1, spring.value)
        scale: 0.92 + 0.08 * spring.value
        radius: Theme.r(28)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        MouseArea { anchors.fill: parent }

        Column {
            id: col
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 8
            spacing: 8

            Rectangle {
                width: parent.width; height: 52
                radius: 26
                color: Theme.surfaceContainerHigh
                MaterialIcon { id: sicon; anchors.left: parent.left; anchors.leftMargin: 18; anchors.verticalCenter: parent.verticalCenter; text: "content_paste_search"; color: Theme.colOnSurfaceVariant }
                TextInput {
                    id: search
                    anchors.left: sicon.right; anchors.leftMargin: 12; anchors.right: clearAll.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                    color: Theme.colOnSurface
                    font.family: Theme.fontFamily; font.pixelSize: 16
                    clip: true
                    onTextChanged: list.currentIndex = 0
                    Text { visible: !search.text; text: "Search clipboard"; color: Theme.colOnSurfaceVariant; font: search.font }
                    Keys.onPressed: e => {
                        const item = win.results[list.currentIndex]
                        if (e.key === Qt.Key_Escape) Ui.close()
                        else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) list.currentIndex = Math.min(list.count - 1, list.currentIndex + 1)
                        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) list.currentIndex = Math.max(0, list.currentIndex - 1)
                        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && item) Clipboard.copy(item)
                        else if (e.key === Qt.Key_Delete && item) Clipboard.remove(item)
                        else if (e.key === Qt.Key_P && (e.modifiers & Qt.ControlModifier) && item) item.pinned ? Clipboard.unpin(item) : Clipboard.pin(item)
                        else return
                        e.accepted = true
                    }
                }
                Chip {
                    id: clearAll
                    anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                    visible: Clipboard.items.length > 0
                    size: 32; icon: "delete_sweep"; text: "Clear all"
                    onClicked: Clipboard.wipe()
                }
            }

            // not installed yet
            Column {
                visible: !Clipboard.available
                width: parent.width
                spacing: 6
                topPadding: 8; bottomPadding: 12
                MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: "content_paste_off"; size: 36; color: Theme.colOnSurfaceVariant }
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: "Clipboard history needs cliphist and wl-clipboard"; font.pixelSize: 14 }
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: "sudo pacman -S cliphist wl-clipboard"; font.family: "monospace"; font.pixelSize: 13; color: Theme.primary }
                StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: "then restart the shell"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
            }

            ListView {
                id: list
                visible: Clipboard.available
                width: parent.width
                height: Math.min(contentHeight, card.parent.height * 0.7 - 90)
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: win.results
                highlightMoveDuration: 0
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool sel: ListView.isCurrentItem
                    width: list.width
                    height: modelData.image ? 92 : Math.min(64, txt.implicitHeight + 22)
                    radius: Theme.r(16)
                    color: sel ? Theme.secondaryContainer : rowMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"
                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: list.currentIndex = row.index
                        onClicked: Clipboard.copy(row.modelData)
                    }
                    MaterialIcon {
                        id: kind
                        anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.pinned ? "keep" : row.modelData.image ? "image" : "notes"
                        fill: row.modelData.pinned ? 1 : 0
                        color: row.modelData.pinned ? Theme.primary : Theme.colOnSurfaceVariant
                        size: 18
                    }
                    Image {
                        id: thumb
                        visible: row.modelData.image
                        anchors.left: kind.right; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter
                        height: 76; width: Math.min(160, implicitWidth * 76 / Math.max(1, implicitHeight))
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        cache: false
                        source: row.modelData.image ? row.modelData.thumb + "?" + win.thumbTick : ""
                    }
                    StyledText {
                        id: txt
                        anchors.left: row.modelData.image ? thumb.right : kind.right; anchors.leftMargin: 12
                        anchors.right: actions.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.text.replace(/\s+/g, " ").slice(0, 300)
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        font.pixelSize: 13; font.weight: Font.Normal
                        color: row.sel ? Theme.colOnSecondaryContainer : Theme.colOnSurface
                    }
                    Row {
                        id: actions
                        anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                        opacity: row.sel || rowMouse.containsMouse ? 1 : 0
                        IconButton { visible: !row.modelData.image; size: 32; icon: "keep"; onClicked: row.modelData.pinned ? Clipboard.unpin(row.modelData) : Clipboard.pin(row.modelData) }
                        IconButton { size: 32; icon: "delete"; onClicked: Clipboard.remove(row.modelData) }
                    }
                }
            }
            StyledText {
                visible: Clipboard.available && list.count === 0
                width: parent.width; height: 48
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: Clipboard.items.length ? "Nothing matches" : "Copy something and it shows up here"
                color: Theme.colOnSurfaceVariant
            }
            StyledText {
                visible: Clipboard.available
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "Enter copies  ·  Delete removes  ·  Ctrl+P pins"
                font.pixelSize: 11; color: Theme.colOnSurfaceVariant
                bottomPadding: 4
            }
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// The full notification panel: a tall drawer at the screen edge with every
// notification, grouped by app. Filter by app, clear a group or everything,
// silent mode. Opens from the bell in the bar, the control centre, or
// Super+Shift+N (qs … ipc call notifications toggle). Esc / click outside closes.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-notifications"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    readonly property bool onLeft: Theme.barPosition === "left"
    property string filter: ""            // app name, "" = all

    Springy {
        id: spring
        open: Ui.panel === "notifs"
        onOpenChanged: if (open) { win.filter = ""; card.forceActiveFocus() }
    }

    // newest first, grouped by app (groups ordered by their newest notification)
    readonly property var all: Notifs.list.slice().reverse()
    readonly property var apps: {
        const seen = []
        for (const n of all) { const a = n.appName || "Other"; if (!seen.includes(a)) seen.push(a) }
        return seen
    }
    function countOf(app) { return all.filter(n => (n.appName || "Other") === app).length }
    readonly property var rows: {
        const out = []
        for (const a of apps) {
            if (filter && a !== filter) continue
            for (const n of all) if ((n.appName || "Other") === a) out.push({ n: n, app: a })
        }
        return out
    }
    onAppsChanged: if (filter && filter !== "__history" && !apps.includes(filter)) filter = ""
    function clearApp(app) { for (const n of all.filter(n => (n.appName || "Other") === app)) n.dismiss() }

    // click outside closes
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.22 * Math.min(1, spring.value)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: Math.min(parent.width - 24, 460)
        anchors.top: parent.top; anchors.topMargin: Theme.edgeInset("top")
        anchors.bottom: parent.bottom; anchors.bottomMargin: Theme.edgeInset("bottom")
        x: win.onLeft ? Theme.edgeInset("left") - (1 - spring.value) * 60
                      : parent.width - width - Theme.edgeInset("right") + (1 - spring.value) * 60
        opacity: Math.min(1, spring.value * 1.4)
        radius: Theme.radiusXL
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        focus: true
        Keys.onEscapePressed: Ui.close()
        Keys.onPressed: e => {
            // Tab / Shift+Tab move through the app filter
            if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) {
                const opts = [""].concat(win.apps)
                const i = opts.indexOf(win.filter)
                win.filter = opts[(i + (e.key === Qt.Key_Tab ? 1 : opts.length - 1)) % opts.length]
                e.accepted = true
            } else if (e.key === Qt.Key_Delete) { win.filter === "__history" ? Notifs.clearHistory() : win.filter ? win.clearApp(win.filter) : Notifs.clearAll(); e.accepted = true }
        }

        MouseArea { anchors.fill: parent }   // clicks inside don't close it

        // header
        Item {
            id: head
            x: 18; y: 16
            width: parent.width - 36
            height: 44
            Column {
                anchors.verticalCenter: parent.verticalCenter
                StyledText { text: "Notifications"; font.pixelSize: 20; font.weight: Font.Bold }
                StyledText {
                    text: (Notifs.count === 0 ? "Nothing new" : Notifs.count + (Notifs.count === 1 ? " notification" : " notifications"))
                          + (win.apps.length > 1 ? " · " + win.apps.length + " apps" : "")
                    font.pixelSize: 12; font.weight: Font.Normal
                    color: Theme.colOnSurfaceVariant
                }
            }
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Chip {
                    size: 34
                    icon: Notifs.dnd ? "notifications_off" : "notifications_active"
                    text: "Silent"
                    selected: Notifs.dnd
                    onClicked: Notifs.setDnd(!Notifs.dnd)
                }
                IconButton { size: 36; icon: "close"; onClicked: Ui.close() }
            }
        }

        // app filter
        Flickable {
            id: filters
            visible: win.apps.length > 1 || Notifs.history.length > 0 || Notifs.anySnoozed
            anchors.left: parent.left; anchors.leftMargin: 14
            anchors.right: parent.right; anchors.rightMargin: 14
            anchors.top: head.bottom; anchors.topMargin: 10
            height: visible ? 36 : 0
            contentWidth: filterRow.implicitWidth
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            Row {
                id: filterRow
                spacing: 6
                Chip { size: 34; text: "All · " + Notifs.count; selected: win.filter === ""; onClicked: win.filter = "" }
                Chip { size: 34; icon: "history"; text: "24 h · " + Notifs.history.length; selected: win.filter === "__history"; onClicked: win.filter = win.filter === "__history" ? "" : "__history" }
                Repeater {
                    model: Object.keys(Notifs.snoozed)
                    Chip {
                        required property string modelData
                        size: 34; icon: "snooze"
                        text: modelData + " " + Notifs.snoozeLabel(modelData) + "  ✕"
                        onClicked: Notifs.unsnooze(modelData)
                    }
                }
                Repeater {
                    model: win.apps
                    Chip {
                        required property string modelData
                        size: 34
                        text: modelData + " · " + win.countOf(modelData)
                        selected: win.filter === modelData
                        onClicked: win.filter = win.filter === modelData ? "" : modelData
                    }
                }
            }
        }

        ListView {
            id: list
            anchors.left: parent.left; anchors.leftMargin: 10
            anchors.right: parent.right; anchors.rightMargin: 10
            anchors.top: filters.bottom; anchors.topMargin: 10
            anchors.bottom: foot.top; anchors.bottomMargin: 6
            visible: Notifs.count > 0 && win.filter !== "__history"
            clip: true
            spacing: 6
            model: win.rows
            boundsBehavior: Flickable.StopAtBounds
            section.property: "app"
            section.delegate: Item {
                required property string section
                width: list.width
                height: 40
                StyledText {
                    anchors.left: parent.left; anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: section + "  ·  " + win.countOf(section)
                    font.pixelSize: 13; font.weight: Font.DemiBold
                    color: Theme.primary
                }
                Chip {
                    anchors.right: parent.right; anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    size: 28
                    icon: "clear_all"
                    text: "Clear"
                    onClicked: win.clearApp(section)
                }
            }
            delegate: NotifCard {
                required property var modelData
                notif: modelData.n
                width: ListView.view.width
            }
            removeDisplaced: Transition { NumberAnimation { property: "y"; duration: Theme.dur(250); easing.type: Easing.OutCubic } }
        }

        // last 24 hours, kept after clearing
        ListView {
            id: hist
            anchors.left: parent.left; anchors.right: parent.right; anchors.margins: 14
            anchors.top: filters.bottom; anchors.topMargin: 10
            anchors.bottom: foot.top; anchors.bottomMargin: 6
            visible: win.filter === "__history"
            clip: true
            spacing: 4
            model: Notifs.history
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                required property var modelData
                width: hist.width
                height: hcol.implicitHeight + 18
                radius: Theme.r(16)
                color: Theme.surfaceContainer
                Column {
                    id: hcol
                    x: 14; y: 9
                    width: parent.width - 28
                    spacing: 2
                    StyledText {
                        width: parent.width
                        text: modelData.app + "  ·  " + Qt.formatTime(new Date(modelData.t), Config.o.clock24h ? "HH:mm" : "h:mm ap")
                        font.pixelSize: 11; color: Theme.colOnSurfaceVariant
                    }
                    StyledText { width: parent.width; text: modelData.summary; elide: Text.ElideRight; font.pixelSize: 13; font.weight: Font.DemiBold }
                    StyledText { width: parent.width; visible: text !== ""; text: modelData.body; maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                }
            }
            StyledText {
                anchors.centerIn: parent
                visible: hist.count === 0
                text: "Nothing in the last 24 hours"
                color: Theme.colOnSurfaceVariant
            }
        }

        // empty state
        Column {
            anchors.centerIn: parent
            visible: Notifs.count === 0 && win.filter !== "__history"
            spacing: 10
            MaterialIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Notifs.dnd ? "notifications_off" : "notifications_none"
                size: 56
                color: Theme.outline
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Notifs.dnd ? "Silent mode is on" : "You're all caught up"
                font.pixelSize: 15
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Notifs.dnd ? "New notifications still land here, without popups." : "New notifications show up here."
                color: Theme.colOnSurfaceVariant
                font.weight: Font.Normal
            }
        }

        // footer: clear
        Item {
            id: foot
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            readonly property bool histMode: win.filter === "__history"
            height: (histMode ? Notifs.history.length : Notifs.count) > 0 ? 60 : 0
            visible: height > 0
            StyledText {
                anchors.left: parent.left; anchors.leftMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                text: "Tab: filter apps · Del: clear"
                font.pixelSize: 11; font.weight: Font.Normal
                color: Theme.colOnSurfaceVariant
            }
            Chip {
                anchors.right: parent.right; anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                size: 38
                filled: true
                icon: "clear_all"
                text: foot.histMode ? "Clear history" : win.filter ? "Clear " + win.filter : "Clear all"
                onClicked: foot.histMode ? Notifs.clearHistory() : win.filter ? win.clearApp(win.filter) : Notifs.clearAll()
            }
        }
    }
}

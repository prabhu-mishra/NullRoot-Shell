import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// Keybind cheatsheet (Super+K): every shortcut from your hyprland.lua,
// grouped, searchable. Read fresh each time it opens, so edits show up.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-keybinds"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown

    readonly property string script: decodeURIComponent(Qt.resolvedUrl("../../scripts/keybinds.py").toString().replace(/^file:\/\//, ""))
    property var binds: []
    readonly property string q: search.text.trim().toLowerCase()
    readonly property var groups: {
        const out = [], by = {}
        for (const b of binds) {
            if (q && !(b.what + " " + b.keys + " " + b.group).toLowerCase().includes(q)) continue
            if (!by[b.group]) { by[b.group] = []; out.push({ name: b.group, rows: by[b.group] }) }
            by[b.group].push(b)
        }
        return out
    }
    readonly property var groupIcons: ({ Shell: "dashboard", Apps: "apps", Windows: "select_window", Workspaces: "view_carousel",
                                         Capture: "screenshot_region", Media: "music_note", Session: "power_settings_new", Other: "keyboard" })

    Process {
        id: reader
        command: ["python3", "-I", win.script]
        stdout: StdioCollector { onStreamFinished: { try { win.binds = JSON.parse(text) } catch (e) { win.binds = [] } } }
    }
    Springy {
        id: spring
        open: Ui.panel === "keybinds"
        onOpenChanged: if (open) { search.text = ""; reader.running = true; search.forceActiveFocus(); flick.contentY = 0 }
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 0.45 * Math.min(1, spring.value)
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }
    }

    Rectangle {
        id: card
        width: Math.min(parent.width - 64, 1180)
        height: Math.min(parent.height - 96, head.height + flow.implicitHeight + 48)
        anchors.centerIn: parent
        anchors.verticalCenterOffset: (1 - spring.value) * 30
        opacity: Math.min(1, spring.value)
        scale: 0.94 + 0.06 * spring.value
        radius: Theme.r(32)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        MouseArea { anchors.fill: parent }

        Item {
            id: head
            x: 24; y: 20
            width: parent.width - 48; height: 52
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 14
                Rectangle {
                    width: 44; height: 44; radius: 22
                    color: Theme.primaryContainer
                    MaterialIcon { anchors.centerIn: parent; text: "keyboard"; fill: 1; color: Theme.colOnPrimaryContainer }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText { text: "Keyboard shortcuts"; font.pixelSize: 20; font.weight: Font.Bold }
                    StyledText { text: win.binds.length + " shortcuts from hyprland.lua"; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
                }
            }
            Rectangle {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 300; height: 46; radius: 23
                color: Theme.surfaceContainerHigh
                MaterialIcon { id: sicon; x: 16; anchors.verticalCenter: parent.verticalCenter; text: "search"; color: Theme.colOnSurfaceVariant }
                TextInput {
                    id: search
                    anchors { left: sicon.right; leftMargin: 10; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    color: Theme.colOnSurface
                    font.family: Theme.fontFamily; font.pixelSize: 15
                    clip: true
                    Text { visible: !search.text; text: "Search shortcuts"; color: Theme.colOnSurfaceVariant; font: search.font }
                    Keys.onEscapePressed: { if (search.text) search.text = ""; else Ui.close() }
                    Keys.onPressed: e => {
                        if (e.key === Qt.Key_Down) { flick.contentY = Math.min(flick.contentHeight - flick.height, flick.contentY + 60); e.accepted = true }
                        else if (e.key === Qt.Key_Up) { flick.contentY = Math.max(0, flick.contentY - 60); e.accepted = true }
                    }
                }
            }
        }

        Flickable {
            id: flick
            anchors { top: head.bottom; topMargin: 16; left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 20; rightMargin: 20; bottomMargin: 20 }
            contentHeight: flow.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Flow {
                id: flow
                width: flick.width
                spacing: 12
                readonly property int cols: Math.max(1, Math.floor((width + spacing) / 360))
                readonly property real colW: (width - spacing * (cols - 1)) / cols

                Repeater {
                    model: win.groups
                    Rectangle {
                        id: grp
                        required property var modelData
                        required property int index
                        width: flow.colW
                        height: gcol.implicitHeight + 24
                        radius: Theme.r(24)
                        color: Theme.surfaceContainerLow
                        // pop in one after another
                        opacity: 0; scale: 0.92
                        Component.onCompleted: popIn.start()
                        SequentialAnimation {
                            id: popIn
                            PauseAnimation { duration: Math.min(6, grp.index) * 40 }
                            ParallelAnimation {
                                NumberAnimation { target: grp; property: "opacity"; to: 1; duration: Theme.dur(200) }
                                NumberAnimation { target: grp; property: "scale"; to: 1; duration: Theme.dur(380); easing.type: Easing.OutBack; easing.overshoot: 1.4 }
                            }
                        }
                        Column {
                            id: gcol
                            x: 14; y: 12
                            width: parent.width - 28
                            spacing: 2
                            Row {
                                spacing: 10
                                bottomPadding: 6
                                MaterialIcon { text: win.groupIcons[grp.modelData.name] ?? "keyboard"; fill: 1; size: 18; color: Theme.primary }
                                StyledText { text: grp.modelData.name; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.primary }
                            }
                            Repeater {
                                model: grp.modelData.rows
                                Item {
                                    required property var modelData
                                    width: gcol.width; height: 34
                                    StyledText {
                                        anchors { left: parent.left; right: caps.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                        text: modelData.what
                                        elide: Text.ElideRight
                                        font.pixelSize: 13; font.weight: Font.Normal
                                    }
                                    Row {
                                        id: caps
                                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                        spacing: 4
                                        Repeater {
                                            model: modelData.keys.split(" + ")
                                            Rectangle {
                                                required property string modelData
                                                height: 26
                                                width: Math.max(26, kt.implicitWidth + 14)
                                                radius: Theme.r(8)
                                                color: modelData === "Super" ? Theme.primary : Theme.surfaceContainerHighest
                                                StyledText {
                                                    id: kt
                                                    anchors.centerIn: parent
                                                    text: modelData
                                                    font.pixelSize: 12; font.weight: Font.DemiBold
                                                    color: modelData === "Super" ? Theme.colOnPrimary : Theme.colOnSurface
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            StyledText {
                visible: win.groups.length === 0
                width: flick.width; height: 80
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: win.binds.length ? "No shortcut matches “" + search.text + "”" : "Reading your shortcuts…"
                color: Theme.colOnSurfaceVariant
            }
        }
    }
}

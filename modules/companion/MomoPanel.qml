import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// Momo's panel (Super+M, or click her): talk to her, and her tasks, timers
// and journal. Opens beside her corner. Esc closes.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-momo-panel"
    WlrLayershell.keyboardFocus: spring.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: spring.shown
    readonly property bool left: Config.o.momoCorner === "bl"
    readonly property real charW: 230 * Config.o.momoSize * 2 / 3
    readonly property string tab: Momo.panelTab
    property alias showMe: spring.open

    Springy {
        id: spring
        open: Ui.panel === "momo"
        onOpenChanged: if (open) { Momo.hush(); focusTimer.restart() }
    }
    Connections {
        target: Momo
        function onDraft(text) { chatInput.text = text; chatInput.cursorPosition = text.length; chatInput.forceActiveFocus() }
    }
    Timer { id: focusTimer; interval: 60; onTriggered: win.focusInput() }
    function focusInput() {
        if (tab === "chat") chatInput.forceActiveFocus()
        else if (tab === "tasks") taskInput.forceActiveFocus()
        else if (tab === "journal") noteInput.forceActiveFocus()
        else card.forceActiveFocus()
    }
    onTabChanged: focusInput()

    // click outside closes (Momo's own corner window sits above this one)
    MouseArea { anchors.fill: parent; onClicked: Ui.close() }

    Rectangle {
        id: card
        width: 430
        height: Math.min(parent.height - 120, 600)
        x: win.left ? win.charW + 30 : parent.width - width - win.charW - 30
        y: parent.height - height - 24 + (1 - spring.value) * 40
        opacity: Math.min(1, spring.value * 1.4)
        scale: 0.94 + 0.06 * spring.value
        transformOrigin: win.left ? Item.BottomLeft : Item.BottomRight
        radius: Theme.r(28)
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.7)
        focus: true
        Keys.onEscapePressed: Ui.close()
        MouseArea { anchors.fill: parent }

        // header: name, mood, tabs
        Row {
            id: head
            x: 18; y: 16
            spacing: 10
            Rectangle {
                width: 38; height: 38; radius: 19
                color: Theme.primaryContainer
                clip: true
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 2
                    width: 54; height: 81
                    source: Qt.resolvedUrl("assets/expressions/" + (Momo.expression === "headpat" ? "affectionate" : Momo.expression) + ".png")
                    sourceSize.height: 160
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                StyledText { text: "Momo"; font.pixelSize: 17; font.weight: Font.Bold }
                StyledText {
                    text: MomoBrain.thinking ? "soch rahi hoon…" : MomoTimer.mode ? MomoTimer.label + " · " + MomoTimer.text
                        : MomoTasks.todayList.length ? MomoTasks.todayList.length + " kaam aaj" : "tera companion ♡"
                    font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant
                }
            }
        }
        IconButton { anchors.right: parent.right; anchors.rightMargin: 12; y: 16; size: 36; icon: "close"; onClicked: Ui.close() }

        Row {
            id: tabs
            x: 14; y: 66
            spacing: 6
            Repeater {
                model: [{ id: "chat", icon: "chat", label: "Chat" }, { id: "tasks", icon: "task_alt", label: "Tasks" },
                        { id: "timer", icon: "timer", label: "Timer" }, { id: "journal", icon: "auto_stories", label: "Journal" }]
                Chip {
                    required property var modelData
                    size: 34; icon: modelData.icon; text: modelData.label
                    selected: win.tab === modelData.id
                    onClicked: Momo.panelTab = modelData.id
                }
            }
        }

        Item {
            id: body
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: tabs.bottom; anchors.bottom: parent.bottom
            anchors.margins: 14; anchors.topMargin: 12

            // ── Chat ──
            Item {
                anchors.fill: parent
                visible: win.tab === "chat"
                ListView {
                    id: chatList
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: chips.top; anchors.bottomMargin: 8
                    clip: true
                    spacing: 8
                    model: MomoBrain.chat
                    onCountChanged: Qt.callLater(positionViewAtEnd)
                    header: StyledText {
                        visible: MomoBrain.chat.length === 0
                        width: chatList.width; height: visible ? implicitHeight + 16 : 0
                        wrapMode: Text.Wrap
                        text: "Bol na, kya karna hai? 😊\nJaise: \"5 baje mummy ko call yaad dilana\", \"25 min focus\", \"volume 40\", \"cyber theme\", \"weather\"."
                        color: Theme.colOnSurfaceVariant; font.pixelSize: 13; font.weight: Font.Normal
                    }
                    delegate: Item {
                        required property var modelData
                        readonly property bool mine: modelData.from === "me"
                        width: chatList.width
                        height: msg.height
                        Rectangle {
                            id: msg
                            anchors.right: parent.mine ? parent.right : undefined
                            width: Math.min(parent.width * 0.85, msgText.implicitWidth + 26)
                            height: msgText.implicitHeight + 18
                            radius: Theme.r(18)
                            color: parent.mine ? Theme.primaryContainer : Theme.surfaceContainerHigh
                            StyledText {
                                id: msgText
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, chatList.width * 0.85 - 26)
                                text: modelData.text
                                wrapMode: Text.Wrap
                                textFormat: Text.PlainText
                                font.pixelSize: 13; font.weight: Font.Normal
                                color: parent.parent.mine ? Theme.colOnPrimaryContainer : Theme.colOnSurface
                            }
                        }
                    }
                    footer: Item {
                        width: chatList.width; height: MomoBrain.thinking ? 30 : 0
                        Row {
                            visible: MomoBrain.thinking
                            spacing: 5; y: 8
                            Repeater {
                                model: 3
                                Rectangle {
                                    required property int index
                                    width: 8; height: 8; radius: 4; color: Theme.primary
                                    SequentialAnimation on opacity { loops: Animation.Infinite; running: MomoBrain.thinking
                                        PauseAnimation { duration: index * 150 } NumberAnimation { to: 0.2; duration: 300 } NumberAnimation { to: 1; duration: 300 } }
                                }
                            }
                        }
                    }
                }
                Flow {
                    id: chips
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: chatBox.top; anchors.bottomMargin: 8
                    spacing: 6
                    Repeater {
                        model: ["Aaj kya hai?", "25 min focus", "Weather", "System status", "Kya kar sakti ho?"]
                        Chip { required property string modelData; size: 30; text: modelData; onClicked: MomoBrain.ask(modelData) }
                    }
                }
                // slash-command list, above the input
                Rectangle {
                    id: cmdPop
                    visible: chatInput.text.startsWith("/") && cmdList.count > 0
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: chatBox.top; anchors.bottomMargin: 6
                    height: Math.min(cmdList.count, 6) * 44 + 12
                    z: 10
                    radius: Theme.r(20)
                    color: Theme.surfaceContainerHighest
                    border.width: 1; border.color: Theme.withAlpha(Theme.outlineVariant, 0.6)
                    ListView {
                        id: cmdList
                        anchors.fill: parent; anchors.margins: 6
                        clip: true
                        model: MomoBrain.suggest(chatInput.text)
                        highlightMoveDuration: 0
                        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                        delegate: Rectangle {
                            id: crow
                            required property var modelData
                            required property int index
                            width: cmdList.width; height: 44
                            radius: Theme.r(14)
                            color: index === cmdList.currentIndex ? Theme.secondaryContainer : cm.containsMouse ? Theme.withAlpha(Theme.colOnSurface, 0.06) : "transparent"
                            MaterialIcon { id: cicon; x: 10; anchors.verticalCenter: parent.verticalCenter; text: crow.modelData.icon; size: 20; color: Theme.primary }
                            Column {
                                anchors.left: cicon.right; anchors.leftMargin: 10; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                                Row {
                                    spacing: 6
                                    StyledText { text: crow.modelData.label; font.pixelSize: 13; font.weight: Font.DemiBold }
                                    StyledText { text: crow.modelData.arg; font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
                                }
                                StyledText { width: parent.width; text: crow.modelData.desc; elide: Text.ElideRight; font.pixelSize: 11; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
                            }
                            MouseArea {
                                id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { cmdList.currentIndex = crow.index; chatInput.complete(); chatInput.forceActiveFocus(); if (crow.modelData.ready) { MomoBrain.ask(chatInput.text.trim()); chatInput.text = "" } }
                            }
                        }
                    }
                }
                Rectangle {
                    id: chatBox
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    height: 48; radius: 24
                    color: Theme.surfaceContainerHigh
                    TextInput {
                        id: chatInput
                        anchors.left: parent.left; anchors.leftMargin: 18; anchors.right: send.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                        color: Theme.colOnSurface; font.family: Theme.fontFamily; font.pixelSize: 14
                        clip: true
                        // "/" opens the command list: ↑↓ to pick, Tab completes, Enter runs
                        readonly property bool picking: cmdPop.visible
                        function complete() {
                            const c = cmdList.model[cmdList.currentIndex]
                            if (c) { text = c.fill; cursorPosition = text.length }
                            return c
                        }
                        onTextChanged: cmdList.currentIndex = 0
                        onAccepted: {
                            if (picking) {
                                const c = complete()
                                if (c && !c.ready) return        // needs something after it: let them type
                            }
                            MomoBrain.ask(text.trim()); text = ""
                        }
                        Keys.onPressed: e => {
                            if (!picking) return
                            if (e.key === Qt.Key_Down) { cmdList.currentIndex = Math.min(cmdList.count - 1, cmdList.currentIndex + 1); e.accepted = true }
                            else if (e.key === Qt.Key_Up) { cmdList.currentIndex = Math.max(0, cmdList.currentIndex - 1); e.accepted = true }
                            else if (e.key === Qt.Key_Tab) { complete(); e.accepted = true }
                        }
                        Keys.onEscapePressed: { if (picking) text = ""; else Ui.close() }
                        Text { visible: !chatInput.text; text: "Momo se kuch bol… ( / for commands)"; color: Theme.colOnSurfaceVariant; font: chatInput.font }
                    }
                    IconButton { id: send; anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; size: 36; style: "filled"; icon: "arrow_upward"
                                 onClicked: { MomoBrain.ask(chatInput.text); chatInput.text = "" } }
                }
            }

            // ── Tasks ──
            Item {
                anchors.fill: parent
                visible: win.tab === "tasks"
                Rectangle {
                    id: taskBox
                    width: parent.width; height: 48; radius: 24
                    color: Theme.surfaceContainerHigh
                    MaterialIcon { id: plus; anchors.left: parent.left; anchors.leftMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "add_task"; color: Theme.primary }
                    TextInput {
                        id: taskInput
                        anchors.left: plus.right; anchors.leftMargin: 10; anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                        color: Theme.colOnSurface; font.family: Theme.fontFamily; font.pixelSize: 14
                        clip: true
                        // "call mom 5 baje", "gym kal subah" — the time is read from the text
                        onAccepted: {
                            const w = MomoBrain.parseWhen(text.toLowerCase())
                            const title = w ? MomoBrain.cleanTitle(w.rest) || text : text
                            const t = MomoTasks.add(title, w?.due ?? "", "normal")
                            if (t && t.due) Momo.say("Done! " + MomoTasks.dueText(t) + " yaad dilaungi. ⏰", "happy", 3000, 0)
                            text = ""
                        }
                        Keys.onEscapePressed: Ui.close()
                        Text { visible: !taskInput.text; text: "Naya kaam… (\"call mom 5 baje\", \"gym kal subah\")"; color: Theme.colOnSurfaceVariant; font: taskInput.font }
                    }
                }
                ListView {
                    id: taskList
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: taskBox.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom
                    clip: true
                    spacing: 4
                    model: MomoTasks.todayList.map(t => ({ t: t, sec: "Aaj" }))
                           .concat(MomoTasks.upcoming.map(t => ({ t: t, sec: "Aage" })))
                           .concat(MomoTasks.history.slice(0, 15).map(t => ({ t: t, sec: "Ho gaya" })))
                    section.property: "sec"
                    section.delegate: StyledText {
                        required property string section
                        text: section; leftPadding: 6; topPadding: 8; bottomPadding: 4
                        font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary
                    }
                    delegate: Rectangle {
                        id: trow
                        required property var modelData
                        readonly property var t: modelData.t
                        readonly property bool late: MomoTasks.isOverdue(t)
                        width: taskList.width; height: 50
                        radius: Theme.r(16)
                        color: tm.containsMouse ? Theme.surfaceContainerHigh : "transparent"
                        MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true }
                        Rectangle {
                            id: check
                            anchors.left: parent.left; anchors.leftMargin: 10; anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24; radius: 12
                            color: trow.t.done ? Theme.primary : "transparent"
                            border.width: 2; border.color: trow.t.done ? Theme.primary : trow.t.priority === "high" ? Theme.errorColor : Theme.outline
                            MaterialIcon { anchors.centerIn: parent; visible: trow.t.done; text: "check"; size: 16; color: Theme.colOnPrimary }
                            MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: MomoTasks.toggle(trow.t.id) }
                        }
                        Column {
                            anchors.left: check.right; anchors.leftMargin: 12; anchors.right: del.left; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                            StyledText { width: parent.width; text: trow.t.title; elide: Text.ElideRight; font.pixelSize: 14; font.weight: Font.Normal
                                         font.strikeout: trow.t.done; color: trow.t.done ? Theme.colOnSurfaceVariant : Theme.colOnSurface }
                            StyledText { visible: !!trow.t.due; text: (trow.late ? "Late · " : "") + MomoTasks.dueText(trow.t); font.pixelSize: 11; font.weight: Font.Normal
                                         color: trow.late ? Theme.errorColor : Theme.colOnSurfaceVariant }
                        }
                        IconButton { id: del; anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter; size: 32; icon: "delete"
                                     opacity: tm.containsMouse ? 1 : 0; onClicked: MomoTasks.remove(trow.t.id) }
                    }
                    StyledText {
                        anchors.centerIn: parent
                        visible: taskList.count === 0
                        text: "Koi kaam nahi. Chill maar. 😌"
                        color: Theme.colOnSurfaceVariant
                    }
                }
            }

            // ── Timer ──
            Item {
                anchors.fill: parent
                visible: win.tab === "timer"
                Item {
                    id: ring
                    width: 200; height: 200
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 6
                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: Theme.surfaceContainerHighest; strokeWidth: 12; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: 100; centerY: 100; radiusX: 88; radiusY: 88; startAngle: 0; sweepAngle: 360 }
                        }
                        ShapePath {
                            strokeColor: MomoTimer.phase === "short" || MomoTimer.phase === "long" ? Theme.tertiary : Theme.primary
                            strokeWidth: 12; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                            PathAngleArc { centerX: 100; centerY: 100; radiusX: 88; radiusY: 88; startAngle: -90
                                           sweepAngle: MomoTimer.mode === "stopwatch" ? (MomoTimer.value / 1000 % 60) * 6 : 360 * (1 - MomoTimer.progress) }
                        }
                    }
                    Column {
                        anchors.centerIn: parent
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: MomoTimer.mode ? MomoTimer.text : "0:00"; font.pixelSize: 40; font.weight: Font.Bold; font.features: { "tnum": 1 } }
                        StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: MomoTimer.mode ? MomoTimer.label + (MomoTimer.mode === "focus" ? " · #" + (MomoTimer.round + 1) : "") + (MomoTimer.paused ? " · paused" : "") : "Ready"
                                     font.pixelSize: 13; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
                    }
                }
                Row {
                    id: ctl
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: ring.bottom; anchors.topMargin: 12
                    spacing: 8
                    visible: MomoTimer.mode !== ""
                    IconButton { size: 44; style: "filled"; icon: MomoTimer.running ? "pause" : "play_arrow"; onClicked: MomoTimer.toggle() }
                    IconButton { size: 44; style: "tonal"; icon: "stop"; onClicked: MomoTimer.stop() }
                    IconButton { size: 44; style: "tonal"; icon: "more_time"; visible: MomoTimer.mode !== "stopwatch"; onClicked: MomoTimer.addMinutes(5) }
                    IconButton { size: 44; style: "tonal"; icon: "skip_next"; visible: MomoTimer.mode === "focus"; onClicked: MomoTimer.skip() }
                }
                Column {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: ctl.visible ? ctl.bottom : ring.bottom; anchors.topMargin: 16
                    spacing: 8
                    StyledText { text: "Focus (Pomodoro)"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary; leftPadding: 4 }
                    Flow {
                        width: parent.width; spacing: 6
                        Repeater { model: [25, 45, 50, 90]
                            Chip { required property int modelData; size: 34; icon: "psychiatry"; text: modelData + " min"; onClicked: MomoTimer.focus(modelData) } }
                    }
                    StyledText { text: "Timer"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary; leftPadding: 4 }
                    Flow {
                        width: parent.width; spacing: 6
                        Repeater { model: [1, 5, 10, 15, 30, 60]
                            Chip { required property int modelData; size: 34; text: modelData + " min"; onClicked: MomoTimer.countdown(modelData) } }
                        Chip { size: 34; icon: "timer"; text: "Stopwatch"; onClicked: MomoTimer.stopwatch() }
                    }
                }
            }

            // ── Journal ──
            Item {
                anchors.fill: parent
                visible: win.tab === "journal"
                Rectangle {
                    id: noteBox
                    width: parent.width; height: 48; radius: 24
                    color: Theme.surfaceContainerHigh
                    MaterialIcon { id: pen; anchors.left: parent.left; anchors.leftMargin: 16; anchors.verticalCenter: parent.verticalCenter; text: "edit_note"; color: Theme.primary }
                    TextInput {
                        id: noteInput
                        anchors.left: pen.right; anchors.leftMargin: 10; anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                        color: Theme.colOnSurface; font.family: Theme.fontFamily; font.pixelSize: 14
                        clip: true
                        onAccepted: { MomoMemory.add(text); if (text.trim()) Momo.react("happy", 1500); text = "" }
                        Keys.onEscapePressed: Ui.close()
                        Text { visible: !noteInput.text; text: "Aaj ka ek pal likh…"; color: Theme.colOnSurfaceVariant; font: noteInput.font }
                    }
                }
                ListView {
                    id: noteList
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: noteBox.bottom; anchors.topMargin: 10; anchors.bottom: parent.bottom
                    clip: true; spacing: 6
                    model: MomoMemory.entries
                    delegate: Rectangle {
                        id: nrow
                        required property var modelData
                        width: noteList.width; height: ncol.implicitHeight + 18
                        radius: Theme.r(16)
                        color: Theme.surfaceContainerLow
                        MouseArea { id: nm; anchors.fill: parent; hoverEnabled: true }
                        MaterialIcon { id: nicon; x: 12; y: 12; size: 18; color: Theme.primary
                                       text: nrow.modelData.kind === "task" ? "task_alt" : nrow.modelData.kind === "focus" ? "psychiatry" : "favorite" }
                        Column {
                            id: ncol
                            anchors.left: nicon.right; anchors.leftMargin: 10; anchors.right: ndel.left; y: 9
                            StyledText { width: parent.width; text: nrow.modelData.text; wrapMode: Text.Wrap; font.pixelSize: 13; font.weight: Font.Normal }
                            StyledText { text: MomoMemory.when(nrow.modelData.at); font.pixelSize: 11; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
                        }
                        IconButton { id: ndel; anchors.right: parent.right; anchors.rightMargin: 4; y: 6; size: 30; icon: "delete"; opacity: nm.containsMouse ? 1 : 0
                                     onClicked: MomoMemory.remove(nrow.modelData.id) }
                    }
                    StyledText { anchors.centerIn: parent; visible: noteList.count === 0; text: "Abhi koi yaad nahi. Pehli likh de! ✨"; color: Theme.colOnSurfaceVariant }
                }
            }
        }
    }
}

import QtQuick
import Quickshell
import "../../config"
import "../../components"
import "../../services"

// The Claude tab inside the open notch (modules/island/Notch.qml): Bit's little
// playground (it wanders, hops, says hi when you poke it, naps when nothing
// happens, and shows how your Claude sessions feel), then each session:
// what it's doing, for how long, click to go there.
Column {
    id: root
    property color ink: Theme.colOnSurface
    property color inkSoft: Theme.colOnSurfaceVariant
    property color panel: Theme.surfaceContainerHighest
    spacing: 10

    property real now: Date.now()
    Timer { interval: 1000; running: root.visible; repeat: true; triggeredOnStart: true; onTriggered: root.now = Date.now() }

    // ── Bit's playground ──
    // nothing from Claude for a while: it falls asleep
    property real lastStir: Date.now()
    Connections { target: ClaudeWatch; function onSessionsChanged() { root.lastStir = Date.now() } }
    readonly property bool sleepy: ClaudeWatch.mood === "idle" && now - lastStir > 180000
    property string poked: ""                   // a mood for a moment after you click it
    readonly property string mood: poked || (sleepy ? "sleeping" : ClaudeWatch.mood)
    readonly property string line: {
        if (bubble.text !== "") return bubble.text
        const s = ClaudeWatch.sessions
        const work = s.filter(x => x.state === "working")
        if (ClaudeWatch.asks.length) return "Claude is asking you something"
        if (work.length === 1) return "Working on " + work[0].project + " · " + ClaudeWatch.since(work[0].since, now)
        if (work.length > 1) return work.length + " Claudes working"
        if (s.some(x => x.state === "done")) return "Done! Your turn"
        if (sleepy && !s.length) return "zzz"
        if (s.length && s.every(x => x.fromProcess)) return s.length === 1 ? "Claude is open in " + s[0].project : s.length + " Claudes open"
        return s.length ? "Waiting for you" : "No Claude running"
    }

    Rectangle {
        id: yard
        width: parent.width
        height: 118
        radius: 18
        color: root.panel
        clip: true

        // the floor, and a couple of little things on it
        Rectangle { x: 14; width: parent.width - 28; y: parent.height - 18; height: 2; radius: 1; color: Theme.withAlpha(root.ink, 0.12) }
        StyledText { x: parent.width - 70; y: parent.height - 34; text: "▮"; color: Theme.withAlpha(Theme.primary, 0.35); font.pixelSize: 14
            SequentialAnimation on opacity { loops: Animation.Infinite; running: yard.visible
                NumberAnimation { to: 0; duration: 530 } NumberAnimation { to: 1; duration: 530 } } }
        StyledText { x: 28; y: parent.height - 33; text: "{ }"; color: Theme.withAlpha(root.ink, 0.18); font.pixelSize: 13; font.family: "monospace" }

        // what it says
        Rectangle {
            id: say
            visible: root.line !== ""
            x: Math.max(8, Math.min(yard.width - width - 8, bit.x + bit.width / 2 - width / 2))
            y: 8
            width: sayText.implicitWidth + 20; height: 26; radius: 13
            color: Theme.withAlpha(root.ink, 0.1)
            Behavior on x { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
            StyledText { id: sayText; anchors.centerIn: parent; text: root.line; color: root.ink; font.pixelSize: 11 }
        }
        Timer { id: bubble; property string text: ""; interval: 2200; onTriggered: text = "" }

        ClaudePet {
            id: bit
            mood: root.mood
            px: 3.4
            y: yard.height - 18 - height + 2
            x: (yard.width - width) / 2
            // which way it faces
            transform: Scale { origin.x: bit.width / 2; xScale: bit.facing }
            property real facing: 1
            Behavior on x { NumberAnimation { id: walk; duration: 1600; easing.type: Easing.InOutSine } }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const hi = ["hi!", "ship it?", "bugs? where", "coffee?", "( •̀ ω •́ )✧", "compiling…", "lgtm", "one more commit"]
                    bubble.text = hi[Math.floor(Math.random() * hi.length)]
                    bubble.restart()
                    root.poked = "happy"; unpoke.restart()
                    root.lastStir = Date.now()
                }
            }
        }
        Timer { id: unpoke; interval: 1600; onTriggered: root.poked = "" }

        // wander now and then when it isn't busy
        Timer {
            running: yard.visible && (root.mood === "idle" || root.mood === "happy")
            interval: 2600 + Math.random() * 2600; repeat: true
            onTriggered: {
                const nx = 16 + Math.random() * (yard.width - bit.width - 32)
                bit.facing = nx < bit.x ? -1 : 1
                walk.duration = 500 + Math.abs(nx - bit.x) * 9
                bit.x = nx
            }
        }
        // busy or asking: back to the middle
        Connections {
            target: root
            function onMoodChanged() { if (root.mood === "working" || root.mood === "asking" || root.mood === "sleeping") { walk.duration = 700; bit.x = (yard.width - bit.width) / 2 } }
        }
    }

    // ── the sessions ──
    Repeater {
        model: ClaudeWatch.sessions
        Rectangle {
            id: row
            required property var modelData
            readonly property var s: modelData
            width: root.width; height: 48; radius: 16
            color: hov.containsMouse ? Theme.withAlpha(root.ink, 0.12) : Theme.withAlpha(root.ink, 0.06)
            Row {
                x: 12; anchors.verticalCenter: parent.verticalCenter
                spacing: 10
                Rectangle {
                    width: 10; height: 10; radius: 5
                    anchors.verticalCenter: parent.verticalCenter
                    color: row.s.state === "working" ? Theme.primary : row.s.state === "asking" || row.s.state === "waiting" ? Theme.tertiary
                         : row.s.state === "done" ? "#7bd88f" : row.s.state === "denied" ? Theme.errorColor : row.s.state === "running" ? Theme.withAlpha(Theme.primary, 0.7) : Theme.withAlpha(root.ink, 0.3)
                    SequentialAnimation on opacity { running: row.s.state === "working"; loops: Animation.Infinite
                        NumberAnimation { to: 0.3; duration: 600 } NumberAnimation { to: 1; duration: 600 } }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    StyledText { text: row.s.project + "  ·  " + ClaudeWatch.words(row.s.state); color: root.ink; font.pixelSize: 13; font.weight: Font.DemiBold }
                    StyledText {
                        width: root.width - 60; elide: Text.ElideRight
                        text: ClaudeWatch.since(row.s.since, root.now) + (row.s.prompt ? "  ·  " + row.s.prompt.split("\n")[0] : "")
                        color: root.inkSoft; font.pixelSize: 11
                    }
                }
            }
            MaterialIcon { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: "open_in_new"; size: 16; color: root.inkSoft }
            MouseArea { id: hov; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ClaudeWatch.focusTerminal(row.s.pids) }
        }
    }
    // running, but the hook isn't set up: say what it would add
    Rectangle {
        visible: ClaudeWatch.sessions.some(x => x.fromProcess) && !ClaudeWatch.asksHooked
        width: root.width; height: hint.implicitHeight + 16; radius: 14
        color: Theme.withAlpha(Theme.primary, 0.12)
        StyledText {
            id: hint
            x: 12; width: parent.width - 24 - setBtn.width - 8; anchors.verticalCenter: parent.verticalCenter
            text: "Add the hook lines to see what Claude is doing, and answer its permission requests here."
            wrapMode: Text.Wrap; font.pixelSize: 11; color: root.ink
        }
        Chip { id: setBtn; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; size: 30; text: "Set it up"; onClicked: Ui.openSettings("accounts") }
    }
    // nothing yet
    Row {
        visible: ClaudeWatch.sessions.length === 0
        spacing: 8
        Chip { size: 32; icon: "terminal"; text: "Open Claude"; filled: true; onClicked: { Ui.close(); Accounts.openClaude("main") } }
        Chip { size: 32; icon: "settings"; text: ClaudeWatch.asksHooked ? "Settings" : "Set it up"; onClicked: Ui.openSettings("accounts") }
    }
}

import QtQuick
import "../config"

// Bit: NullRoot's own little pixel creature for the Claude dock. A round
// coral blob with square eyes, drawn cell by cell, with a mood:
//   idle      breathes, blinks
//   thinking  looks up, thought bubbles rise
//   working   types on a tiny laptop; what Claude uses floats over it (tool)
//   asking    waves at you with a "!"
//   error     X eyes and a shake (something Claude ran failed)
//   happy     jumps, sparkles
//   sad       squashed (you said no)
//   sleeping  naps, z's drift up
Item {
    id: root
    property string mood: "idle"
    property string tool: ""                    // working: bash · edit · read · web · agent · other
    property real px: 4                         // one pixel cell
    property color body: "#d97757"
    property color shade: Qt.darker(body, 1.35)
    property color ink: "#2a1812"
    implicitWidth: 12 * px
    implicitHeight: 11 * px + extra.height

    readonly property var shape: [
        "....XXXX....",
        "..XXXXXXXX..",
        ".XXXXXXXXXX.",
        ".XXXXXXXXXX.",
        "XXXXXXXXXXXX",
        "XXXXXXXXXXXX",
        "XXXXXXXXXXXX",
        "XXXXXXXXXXXX",
        ".XXXXXXXXXX.",
        "..XXXXXXXX..",
        "..DD....DD.."
    ]
    // eyes and mouth for each mood: [row, col]
    property bool blink: false
    property int look: 0                        // -1 left · 0 · 1 right
    readonly property var face: {
        const eyes = (row, dx) => [[row, 3 + dx], [row, 4 + dx], [row + 1, 3 + dx], [row + 1, 4 + dx],
                                   [row, 7 + dx], [row, 8 + dx], [row + 1, 7 + dx], [row + 1, 8 + dx]]
        const shut = [[5, 3], [5, 4], [5, 7], [5, 8]]
        switch (mood) {
        case "thinking": return (blink ? [[4, 4], [4, 5], [4, 8], [4, 9]] : eyes(3, 1)).concat([[7, 7]])
        case "working": return blink ? [[6, 3 + look], [6, 4 + look], [6, 7 + look], [6, 8 + look]] : eyes(5, look)
        case "asking": return eyes(4, 0).concat([[7, 5], [7, 6], [8, 5], [8, 6]])
        case "error": return [[3, 2], [3, 4], [4, 3], [5, 2], [5, 4], [3, 7], [3, 9], [4, 8], [5, 7], [5, 9],
                              [8, 4], [7, 5], [7, 6], [8, 7]]
        case "happy": return [[5, 2], [4, 3], [5, 4], [5, 7], [4, 8], [5, 9], [7, 4], [8, 5], [8, 6], [7, 7]]
        case "sad": return shut.concat([[3, 3], [3, 8], [8, 4], [7, 5], [7, 6], [8, 7]])
        case "sleeping": return shut.concat([[7, 5], [7, 6]])
        }
        return (blink ? shut : eyes(4, 0)).concat([[7, 5], [7, 6]])
    }
    function inked(r, c) { return face.some(p => p[0] === r && p[1] === c) }

    readonly property string toolIcon: ({ bash: "terminal", edit: "edit", read: "search", web: "language", agent: "smart_toy", other: "build" })[tool] ?? ""

    // ── life ──
    Timer {
        running: root.visible && ["idle", "asking", "thinking", "working"].includes(root.mood)
        interval: 2600 + Math.random() * 1800; repeat: true
        onTriggered: { root.blink = true; unblink.restart() }
    }
    Timer { id: unblink; interval: 140; onTriggered: root.blink = false }
    Timer {   // glances around the screen while it types
        running: root.visible && root.mood === "working"
        interval: 1100; repeat: true
        onTriggered: root.look = root.look === 0 ? (Math.random() < 0.5 ? -1 : 1) : 0
    }
    onMoodChanged: { look = 0; blink = false }

    // what floats over it: the tool · ! · ✕ · z · thought bubbles · sparkles
    Item {
        id: extra
        width: parent.width; height: root.px * 4
        readonly property string mark: root.mood === "asking" ? "!" : root.mood === "error" ? "!"
                                     : root.mood === "working" && root.toolIcon === "" ? "···" : ""
        StyledText {
            id: markText
            visible: extra.mark !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            text: extra.mark
            font.pixelSize: root.px * 3.6; font.weight: Font.Black
            color: root.mood === "error" ? Theme.errorColor : root.mood === "asking" ? Theme.primary : Theme.colOnSurfaceVariant
        }
        // what Claude is using, bobbing over its head
        MaterialIcon {
            id: toolMark
            visible: root.mood === "working" && root.toolIcon !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            text: root.toolIcon
            size: Math.max(7, root.px * 3.6); fill: 1
            color: Theme.primary
        }
        SequentialAnimation {
            running: root.visible && ["asking", "working", "error"].includes(root.mood); loops: Animation.Infinite
            ParallelAnimation {
                NumberAnimation { target: markText; property: "anchors.bottomMargin"; from: 0; to: root.px; duration: 500; easing.type: Easing.InOutSine }
                NumberAnimation { target: toolMark; property: "anchors.bottomMargin"; from: 0; to: root.px; duration: 500; easing.type: Easing.InOutSine }
            }
            ParallelAnimation {
                NumberAnimation { target: markText; property: "anchors.bottomMargin"; from: root.px; to: 0; duration: 500; easing.type: Easing.InOutSine }
                NumberAnimation { target: toolMark; property: "anchors.bottomMargin"; from: root.px; to: 0; duration: 500; easing.type: Easing.InOutSine }
            }
        }

        // thinking: bubbles rise from its head, small to big
        Repeater {
            model: root.mood === "thinking" ? 3 : 0
            Rectangle {
                required property int index
                readonly property real d: root.px * [1, 1.5, 2.2][index]
                x: root.width * [0.62, 0.76, 0.9][index] - d / 2
                y: extra.height - root.px * [0.6, 2, 3.8][index] - d / 2
                width: d; height: d; radius: d / 2
                color: Theme.colOnSurfaceVariant
                opacity: 0
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    PauseAnimation { duration: index * 300 }
                    NumberAnimation { to: 0.9; duration: 300 }
                    PauseAnimation { duration: 900 - index * 300 }
                    NumberAnimation { to: 0; duration: 400 }
                    PauseAnimation { duration: 300 }
                }
            }
        }

        // sleeping: z's drift up and fade, one after another
        Repeater {
            model: root.mood === "sleeping" ? 2 : 0
            StyledText {
                id: zee
                required property int index
                text: "z"
                font.pixelSize: root.px * (2.6 + index * 0.8); font.weight: Font.Black
                color: Theme.colOnSurfaceVariant
                x: root.width * 0.62
                y: extra.height - height
                opacity: 0
                SequentialAnimation {
                    running: zee.visible; loops: Animation.Infinite
                    PauseAnimation { duration: zee.index * 1100 }
                    ParallelAnimation {
                        NumberAnimation { target: zee; property: "y"; from: extra.height - zee.height + root.px; to: -root.px * 2; duration: 2200; easing.type: Easing.OutSine }
                        NumberAnimation { target: zee; property: "x"; from: root.width * 0.58; to: root.width * 0.9; duration: 2200; easing.type: Easing.InOutSine }
                        SequentialAnimation {
                            NumberAnimation { target: zee; property: "opacity"; from: 0; to: 1; duration: 500 }
                            PauseAnimation { duration: 900 }
                            NumberAnimation { target: zee; property: "opacity"; to: 0; duration: 800 }
                        }
                    }
                    PauseAnimation { duration: 1100 - zee.index * 1100 }
                }
            }
        }

        // sparkles when it's done
        Repeater {
            model: root.mood === "happy" ? 3 : 0
            StyledText {
                required property int index
                x: [0, root.width * 0.8, root.width * 0.45][index]
                y: [root.px, 0, -root.px][index]
                text: "✦"
                font.pixelSize: root.px * (2.4 + index * 0.6)
                color: index === 1 ? Theme.tertiary : Theme.primary
                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    PauseAnimation { duration: index * 220 }
                    NumberAnimation { from: 0.2; to: 1; duration: 380 }
                    NumberAnimation { from: 1; to: 0.2; duration: 380 }
                }
            }
        }
    }

    Item {
        id: sprite
        y: extra.height
        width: 12 * root.px; height: 11 * root.px
        transformOrigin: Item.Bottom

        // the body, cell by cell
        Repeater {
            model: 12 * 11
            Rectangle {
                required property int index
                readonly property int r: Math.floor(index / 12)
                readonly property int c: index % 12
                readonly property string cell: root.shape[r].charAt(c)
                visible: cell !== "."
                x: c * root.px; y: r * root.px
                width: root.px + 0.5; height: root.px + 0.5
                color: root.inked(r, c) ? root.ink : cell === "D" ? root.shade : root.body
            }
        }
        // a lighter cheek / shine
        Rectangle { x: 2 * root.px; y: 2 * root.px; width: root.px; height: root.px; color: Qt.lighter(root.body, 1.35); opacity: 0.8 }

        // asking: one arm up, waving at you
        Rectangle {
            visible: root.mood === "asking"
            x: 10.6 * root.px; y: 2.6 * root.px
            width: 1.3 * root.px; height: 3.4 * root.px
            radius: root.px * 0.3
            color: root.body
            transformOrigin: Item.Bottom
            Rectangle { width: parent.width; height: parent.width; radius: root.px * 0.4; color: Qt.lighter(root.body, 1.15) }
            SequentialAnimation on rotation {
                running: root.visible && root.mood === "asking"; loops: Animation.Infinite
                NumberAnimation { from: -10; to: 30; duration: 220; easing.type: Easing.InOutSine }
                NumberAnimation { from: 30; to: -10; duration: 220; easing.type: Easing.InOutSine }
                NumberAnimation { from: -10; to: 30; duration: 220; easing.type: Easing.InOutSine }
                NumberAnimation { from: 30; to: -10; duration: 220; easing.type: Easing.InOutSine }
                PauseAnimation { duration: 700 }
            }
        }

        // working: a tiny laptop in front of it, hands tapping the keys
        Item {
            visible: root.mood === "working"
            anchors.fill: parent
            // the lid, seen from behind, with a glowing dot
            Rectangle {
                id: lid
                x: 2.5 * root.px; y: 7.2 * root.px
                width: 7 * root.px; height: 2.8 * root.px
                radius: root.px * 0.5
                color: "#4b505e"
                border.width: Math.max(1, root.px * 0.3); border.color: "#646a7a"
                Rectangle {
                    anchors.centerIn: parent
                    width: root.px; height: root.px; radius: root.px * 0.5
                    color: Theme.primary
                    SequentialAnimation on opacity {
                        running: root.visible && root.mood === "working"; loops: Animation.Infinite
                        NumberAnimation { to: 0.35; duration: 700 } NumberAnimation { to: 1; duration: 700 }
                    }
                }
            }
            // the keyboard
            Rectangle {
                x: 1.4 * root.px; y: 10 * root.px
                width: 9.2 * root.px; height: root.px
                radius: root.px * 0.4
                color: "#646a7a"
            }
            // hands, taking turns
            Repeater {
                model: 2
                Rectangle {
                    id: hand
                    required property int index
                    x: (index === 0 ? 1.4 : 9.4) * root.px
                    y: 8.8 * root.px
                    width: 1.2 * root.px; height: 1.2 * root.px
                    radius: root.px * 0.35
                    color: Qt.lighter(root.body, 1.1)
                    SequentialAnimation on y {
                        running: root.visible && root.mood === "working"; loops: Animation.Infinite
                        PauseAnimation { duration: hand.index * 110 }
                        NumberAnimation { to: 9.4 * root.px; duration: 90 }
                        NumberAnimation { to: 8.8 * root.px; duration: 90 }
                        PauseAnimation { duration: 140 - hand.index * 110 + Math.random() * 120 }
                    }
                }
            }
        }
    }

    // ── how it moves ──
    SequentialAnimation {   // thinking: a slow, puzzled sway
        running: root.visible && root.mood === "thinking"; loops: Animation.Infinite
        NumberAnimation { target: sprite; property: "rotation"; to: -4; duration: 900; easing.type: Easing.InOutSine }
        NumberAnimation { target: sprite; property: "rotation"; to: 4; duration: 1200; easing.type: Easing.InOutSine }
        NumberAnimation { target: sprite; property: "rotation"; to: 0; duration: 600; easing.type: Easing.InOutSine }
        PauseAnimation { duration: 500 }
        onStopped: sprite.rotation = 0
    }
    SequentialAnimation {   // working: a little bounce in its seat
        running: root.visible && root.mood === "working"; loops: Animation.Infinite
        NumberAnimation { target: sprite; property: "y"; to: extra.height - root.px * 0.5; duration: 300; easing.type: Easing.OutQuad }
        NumberAnimation { target: sprite; property: "y"; to: extra.height; duration: 300; easing.type: Easing.InQuad }
        onStopped: sprite.y = extra.height
    }
    SequentialAnimation {   // asking: a hop now and then, between waves
        running: root.visible && root.mood === "asking"; loops: Animation.Infinite
        PauseAnimation { duration: 600 }
        NumberAnimation { target: sprite; property: "y"; to: extra.height - root.px * 1.2; duration: 180; easing.type: Easing.OutQuad }
        NumberAnimation { target: sprite; property: "y"; to: extra.height; duration: 220; easing.type: Easing.OutBounce }
        PauseAnimation { duration: 680 }
        onStopped: sprite.y = extra.height
    }
    SequentialAnimation {   // error: a shake, then a sigh
        running: root.visible && root.mood === "error"; loops: Animation.Infinite
        NumberAnimation { target: sprite; property: "x"; to: -root.px; duration: 50 }
        NumberAnimation { target: sprite; property: "x"; to: root.px; duration: 80 }
        NumberAnimation { target: sprite; property: "x"; to: -root.px; duration: 80 }
        NumberAnimation { target: sprite; property: "x"; to: 0; duration: 50 }
        PauseAnimation { duration: 900 }
        onStopped: sprite.x = 0
    }
    SequentialAnimation {   // happy: a jump
        running: root.visible && root.mood === "happy"; loops: Animation.Infinite
        NumberAnimation { target: sprite; property: "y"; to: extra.height - root.px * 3; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { target: sprite; property: "y"; to: extra.height; duration: 300; easing.type: Easing.OutBounce }
        PauseAnimation { duration: 700 }
        onStopped: sprite.y = extra.height
    }
    SequentialAnimation {   // breathe when idle, slower asleep
        running: root.visible && (root.mood === "idle" || root.mood === "sleeping"); loops: Animation.Infinite
        NumberAnimation { target: sprite; property: "scale"; to: 1.04; duration: root.mood === "sleeping" ? 2000 : 1400; easing.type: Easing.InOutSine }
        NumberAnimation { target: sprite; property: "scale"; to: 1; duration: root.mood === "sleeping" ? 2000 : 1400; easing.type: Easing.InOutSine }
        onStopped: sprite.scale = 1
    }
    // sad: squashed a little
    Binding { target: sprite; property: "scale"; value: 0.92; when: root.mood === "sad" }
}

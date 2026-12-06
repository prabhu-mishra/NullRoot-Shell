import QtQuick
import "../config"

// Bit: NullRoot's own little pixel creature for the Claude dock. A round
// coral blob with square eyes, drawn cell by cell, with a mood:
// idle · working · asking · happy · sad · sleeping.
Item {
    id: root
    property string mood: "idle"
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
    property int look: 0                        // -1 left · 0 · 1 right (working)
    readonly property var face: {
        const open = (dx) => [[4, 3 + dx], [4, 4 + dx], [5, 3 + dx], [5, 4 + dx], [4, 7 + dx], [4, 8 + dx], [5, 7 + dx], [5, 8 + dx]]
        const shut = [[5, 3], [5, 4], [5, 7], [5, 8]]
        switch (mood) {
        case "working": return open(look).concat([[7, 5], [7, 6]])
        case "asking": return open(0).concat([[7, 5], [7, 6], [8, 5], [8, 6]])
        case "happy": return [[5, 2], [4, 3], [5, 4], [5, 7], [4, 8], [5, 9], [7, 4], [8, 5], [8, 6], [7, 7]]
        case "sad": return shut.concat([[3, 3], [3, 8], [8, 4], [7, 5], [7, 6], [8, 7]])
        case "sleeping": return shut.concat([[7, 5], [7, 6]])
        }
        return (blink ? shut : open(0)).concat([[7, 5], [7, 6]])
    }
    function inked(r, c) { return face.some(p => p[0] === r && p[1] === c) }

    // ── life ──
    Timer {
        running: root.visible && (root.mood === "idle" || root.mood === "asking")
        interval: 2600 + Math.random() * 1800; repeat: true
        onTriggered: { root.blink = true; unblink.restart() }
    }
    Timer { id: unblink; interval: 140; onTriggered: root.blink = false }
    Timer {
        running: root.visible && root.mood === "working"
        interval: 700; repeat: true
        onTriggered: root.look = root.look === 0 ? (Math.random() < 0.5 ? -1 : 1) : 0
    }

    // what floats over it: ! … z ✦
    Item {
        id: extra
        width: parent.width; height: root.px * 4
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            text: root.mood === "asking" ? "!" : root.mood === "sleeping" ? "z" : root.mood === "working" ? "···" : ""
            font.pixelSize: root.px * 3.6; font.weight: Font.Black
            color: root.mood === "asking" ? Theme.primary : Theme.colOnSurfaceVariant
            SequentialAnimation on anchors.bottomMargin {
                running: root.visible && root.mood !== "idle"; loops: Animation.Infinite
                NumberAnimation { from: 0; to: root.px; duration: 500; easing.type: Easing.InOutSine }
                NumberAnimation { from: root.px; to: 0; duration: 500; easing.type: Easing.InOutSine }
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
    }

    // ── how it moves ──
    states: [
        State { name: "working"; when: root.mood === "working" },
        State { name: "asking"; when: root.mood === "asking" },
        State { name: "happy"; when: root.mood === "happy" },
        State { name: "sad"; when: root.mood === "sad" }
    ]
    SequentialAnimation {   // hop while it works
        running: root.visible && root.mood === "working"; loops: Animation.Infinite
        NumberAnimation { target: sprite; property: "y"; to: extra.height - root.px * 1.5; duration: 260; easing.type: Easing.OutQuad }
        NumberAnimation { target: sprite; property: "y"; to: extra.height; duration: 260; easing.type: Easing.InQuad }
        PauseAnimation { duration: 180 }
        onStopped: sprite.y = extra.height
    }
    SequentialAnimation {   // wiggle while it asks
        running: root.visible && root.mood === "asking"; loops: Animation.Infinite
        NumberAnimation { target: sprite; property: "rotation"; to: -8; duration: 120 }
        NumberAnimation { target: sprite; property: "rotation"; to: 8; duration: 160 }
        NumberAnimation { target: sprite; property: "rotation"; to: 0; duration: 120 }
        PauseAnimation { duration: 900 }
        onStopped: sprite.rotation = 0
    }
    SequentialAnimation {   // a jump when it's done
        running: root.visible && root.mood === "happy"; loops: Animation.Infinite
        NumberAnimation { target: sprite; property: "y"; to: extra.height - root.px * 3; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { target: sprite; property: "y"; to: extra.height; duration: 300; easing.type: Easing.OutBounce }
        PauseAnimation { duration: 700 }
        onStopped: sprite.y = extra.height
    }
    SequentialAnimation {   // breathe when idle or asleep
        running: root.visible && (root.mood === "idle" || root.mood === "sleeping"); loops: Animation.Infinite
        NumberAnimation { target: sprite; property: "scale"; to: 1.04; duration: 1400; easing.type: Easing.InOutSine }
        NumberAnimation { target: sprite; property: "scale"; to: 1; duration: 1400; easing.type: Easing.InOutSine }
        onStopped: sprite.scale = 1
    }
    // sad: squashed a little
    Binding { target: sprite; property: "scale"; value: 0.92; when: root.mood === "sad" }
}

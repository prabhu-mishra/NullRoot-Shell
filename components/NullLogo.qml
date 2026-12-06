import QtQuick
import "../config"

// The NullRoot-Shell logo (assets/logo.svg), drawn live so it can move and take
// the theme's colours: the root prompt "#" with a waiting cursor "_".
//   tile:    the dark rounded tile and the faint ring behind it
//   brand:   the logo's own colours instead of the theme's
//   animate: builds itself in (strokes slide in one by one), then the cursor
//            blinks and the ring breathes. play() runs it again.
//   alive:   a small wiggle when hovered, a hop on click (the bar's start button)
Item {
    id: root
    property real size: 64
    property bool tile: true
    property bool brand: false
    property bool animate: true
    property bool blink: true
    property bool hovered: false

    property color strokeA: brand ? "#ffb68b" : Theme.primary          // the upright strokes and the cursor
    property color strokeB: brand ? "#c8ca94" : Theme.tertiary         // the cross strokes
    property color tileTop: brand ? "#2e221c" : Theme.surfaceContainerHighest
    property color tileBottom: brand ? "#140d0a" : Theme.surfaceContainerLow

    implicitWidth: size
    implicitHeight: size
    width: size; height: size

    readonly property real k: size / 512        // the logo is drawn on a 512 grid

    // 0 → 1 for each part of the build-in
    property real pUp1: 1
    property real pUp2: 1
    property real pX1: 1
    property real pX2: 1
    property real pCur: 1
    property real pRing: 1

    function play() {
        if (!animate) return
        pUp1 = pUp2 = pX1 = pX2 = pCur = pRing = 0
        build.restart()
    }
    Component.onCompleted: play()

    SequentialAnimation {
        id: build
        NumberAnimation { target: root; property: "pRing"; to: 1; duration: Theme.dur(380); easing.type: Easing.OutCubic }
        ParallelAnimation {
            NumberAnimation { target: root; property: "pUp1"; to: 1; duration: Theme.dur(420); easing.type: Easing.OutBack }
            SequentialAnimation { PauseAnimation { duration: Theme.dur(90) }
                NumberAnimation { target: root; property: "pUp2"; to: 1; duration: Theme.dur(420); easing.type: Easing.OutBack } }
            SequentialAnimation { PauseAnimation { duration: Theme.dur(220) }
                NumberAnimation { target: root; property: "pX1"; to: 1; duration: Theme.dur(420); easing.type: Easing.OutBack } }
            SequentialAnimation { PauseAnimation { duration: Theme.dur(310) }
                NumberAnimation { target: root; property: "pX2"; to: 1; duration: Theme.dur(420); easing.type: Easing.OutBack } }
        }
        NumberAnimation { target: root; property: "pCur"; to: 1; duration: Theme.dur(260); easing.type: Easing.OutBack }
    }

    // the whole mark: hover wiggle / click hop
    Item {
        id: mark
        anchors.fill: parent
        transformOrigin: Item.Center
        rotation: root.hovered ? -6 : 0
        scale: root.hovered ? 1.06 : 1
        Behavior on rotation { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.OutBack } }
        Behavior on scale { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.OutBack } }

        Rectangle {
            visible: root.tile
            x: 24 * root.k; y: 24 * root.k
            width: 464 * root.k; height: width
            radius: 132 * root.k
            gradient: Gradient {
                GradientStop { position: 0; color: root.tileTop }
                GradientStop { position: 1; color: root.tileBottom }
            }
        }
        // the faint ring, breathing slowly
        Item {
          anchors.fill: parent
          visible: root.tile
          opacity: root.pRing
          scale: 0.7 + 0.3 * root.pRing
          Rectangle {
            id: ring
            x: (256 - 150 - 13) * root.k; y: x
            width: (300 + 26) * root.k; height: width
            radius: width / 2
            color: "transparent"
            border.width: 26 * root.k
            border.color: Qt.alpha(root.strokeA, 0.13)
            SequentialAnimation on scale {
                running: root.tile && root.animate && root.pRing === 1
                loops: Animation.Infinite
                NumberAnimation { to: 1.05; duration: 2200; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 2200; easing.type: Easing.InOutSine }
            }
          }
        }

        // the "#", tilted like the logo
        Item {
            x: 0; y: 0; width: 512 * root.k; height: width
            transform: Rotation { origin.x: 236 * root.k; origin.y: 256 * root.k; angle: -12 }

            // upright strokes grow from the middle; cross strokes slide in from the left
            component Stroke: Rectangle {
                property real p: 1
                property bool upright: true
                property real bx; property real by; property real bw; property real bh
                radius: (upright ? bw : bh) / 2 * root.k
                x: (upright ? bx : bx - 60 * (1 - p)) * root.k
                y: (upright ? by + bh / 2 * (1 - p) : by) * root.k
                width: (upright ? bw : bw * Math.max(0.15, p)) * root.k
                height: (upright ? bh * Math.max(0.12, p) : bh) * root.k
                opacity: Math.min(1, p * 2)
            }
            Stroke { bx: 186; by: 132; bw: 34; bh: 248; p: root.pUp1; color: root.strokeA }
            Stroke { bx: 266; by: 132; bw: 34; bh: 248; p: root.pUp2; color: root.strokeA }
            Stroke { upright: false; bx: 128; by: 198; bw: 230; bh: 34; p: root.pX1; color: root.strokeB }
            Stroke { upright: false; bx: 118; by: 280; bw: 230; bh: 34; p: root.pX2; color: root.strokeB }
        }

        // the cursor "_", blinking like a terminal waiting for you
        Item {
          anchors.fill: parent
          opacity: root.pCur
          Rectangle {
            id: cursor
            x: 352 * root.k; y: 318 * root.k
            width: 64 * root.k * root.pCur; height: 30 * root.k
            radius: 9 * root.k
            color: root.strokeA
            SequentialAnimation on opacity {
                running: root.blink && root.pCur === 1
                loops: Animation.Infinite
                PauseAnimation { duration: 560 }
                NumberAnimation { to: 0; duration: 90 }
                PauseAnimation { duration: 470 }
                NumberAnimation { to: 1; duration: 90 }
                onStopped: cursor.opacity = 1
            }
          }
        }
    }
}

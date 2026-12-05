import QtQuick
import "../config"

// M3 Expressive loading indicator: a shape that keeps turning and morphing
// into the next one. `contained` puts it on a round container.
Item {
    id: root
    property bool running: true
    property bool contained: false
    property color color: contained ? Theme.colOnPrimaryContainer : Theme.primary
    property color containerColor: Theme.primaryContainer
    property var sequence: ["softburst", "cookie9", "pentagon", "pill", "sunny", "cookie4", "oval"]
    property int step: 0
    property int interval: 650
    implicitWidth: 48; implicitHeight: 48

    Rectangle {
        visible: root.contained
        anchors.fill: parent
        radius: width / 2
        color: root.containerColor
    }
    M3Shape {
        id: s
        anchors.centerIn: parent
        width: parent.width * (root.contained ? 0.62 : 0.86)
        height: width
        color: root.color
        shape: root.sequence[root.step % root.sequence.length]
        morphDuration: root.interval * 0.8
        // a steady turn, plus a kick on every morph
        property real kick: 0
        rotation: spin + kick
        property real spin: 0
        NumberAnimation on spin { running: root.running && Theme.animate; from: 0; to: 360; duration: 4200; loops: Animation.Infinite }
        Behavior on kick { NumberAnimation { duration: root.interval * 0.8; easing.type: Easing.OutBack } }
    }
    Timer {
        interval: root.interval
        repeat: true
        running: root.running && Theme.animate && root.visible
        onTriggered: { root.step++; s.kick += 90 }
    }
}

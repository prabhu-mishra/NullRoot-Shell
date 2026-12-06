import QtQuick
import "../../config"

// Momo herself: her drawn expressions, a gentle breathing bob, blinking,
// and a little hop whenever her expression changes.
// Art: Momo project, by the same author (MIT within NullRoot-Shell).
Item {
    id: root
    property string expression: "idle"
    property bool lively: true                  // false: hold still (reduced motion)
    implicitHeight: 230
    implicitWidth: implicitHeight * 2 / 3

    readonly property var files: ({
        idle: "idle", blink: "idle-blink", happy: "happy", pout: "pout", sleepy: "sleepy",
        curious: "curious", affectionate: "affectionate", headpat: "affectionate"
    })
    property bool blinking: false
    readonly property string shown: expression === "idle" && blinking ? "blink" : expression

    // blink every few seconds while idle
    Timer {
        interval: 2600 + Math.random() * 3000
        repeat: true
        running: root.lively && root.expression === "idle" && root.visible
        onTriggered: { root.blinking = true; unblink.restart(); interval = 2600 + Math.random() * 3000 }
    }
    Timer { id: unblink; interval: 140; onTriggered: root.blinking = false }

    // hop when the expression changes
    property real hop: 0
    onExpressionChanged: if (lively) hopAnim.restart()
    SequentialAnimation {
        id: hopAnim
        NumberAnimation { target: root; property: "hop"; to: -14; duration: 140; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "hop"; to: 0; duration: 420; easing.type: Easing.OutBounce }
    }

    Item {
        id: body
        width: parent.width; height: parent.height
        y: root.hop + bob
        property real bob: 0
        SequentialAnimation on bob {
            running: root.lively && root.visible
            loops: Animation.Infinite
            NumberAnimation { to: -3; duration: 2100; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0; duration: 2100; easing.type: Easing.InOutSine }
        }
        // every expression stays loaded, so switching never flickers
        Repeater {
            model: ["idle", "blink", "happy", "pout", "sleepy", "curious", "affectionate"]
            Image {
                required property string modelData
                anchors.fill: parent
                source: Qt.resolvedUrl("assets/expressions/" + root.files[modelData] + ".png")
                sourceSize.height: Math.ceil(root.height * 1.5)
                fillMode: Image.PreserveAspectFit
                smooth: true; mipmap: true
                visible: modelData === (root.shown === "headpat" ? "affectionate" : root.shown in root.files ? root.shown : "idle")
            }
        }
    }
}

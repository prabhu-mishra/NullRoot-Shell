import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../config"
import "../../components"
import "../../services"

// Momo in a bottom corner of the screen. Normally only her head peeks over
// the edge; she comes out to talk, when you hover her, or when her panel is
// open. Left click: open her panel · right click: headpat.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    readonly property bool left: Config.o.momoCorner === "bl"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "nullroot-momo"
    anchors { bottom: true; left: win.left; right: !win.left }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: Momo.visible || slide.value > 0.01

    readonly property real charH: 230 * Config.o.momoSize
    readonly property real charW: charH * 2 / 3
    implicitWidth: charW + 360
    implicitHeight: charH + 160
    mask: Region {
        item: hit
        Region { item: bubble.visible ? bubble : null }
    }

    // 0 = gone (hidden), 1 = peeking, 2 = all the way out
    readonly property real target: !Momo.visible ? 0 : (Momo.out || Momo.panelOpen) ? 2 : hover.containsMouse ? 1.35 : 1
    property real level: target
    Behavior on level { SpringAnimation { spring: 3.2; damping: 0.32; epsilon: 0.005 } }
    QtObject { id: slide; readonly property real value: win.level }

    // how far she's risen above the bottom edge
    readonly property real risen: level <= 1 ? level * charH * 0.4 : charH * (0.4 + 0.6 * (level - 1))

    MomoCharacter {
        id: momo
        height: win.charH
        width: win.charW
        x: win.left ? 10 : win.width - width - 10
        y: win.height - win.risen
        expression: hover.containsMouse && !Momo.reaction && Momo.mood === "idle" && !Momo.panelOpen ? "curious" : Momo.expression
        lively: Config.o.motion > 0
    }
    // the part of her you can touch (what's above the screen edge)
    Item {
        id: hit
        x: momo.x + momo.width * 0.12
        y: Math.max(0, momo.y + momo.height * 0.04)
        width: momo.width * 0.76
        height: Math.max(0, win.height - y)
        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: m => {
                if (m.button === Qt.RightButton) Momo.pat()
                else { Momo.sound("pop"); Ui.toggle("momo") }
            }
        }
    }

    // speech bubble beside her head
    Rectangle {
        id: bubble
        visible: Momo.bubble !== "" && win.level > 1.5 && !Momo.panelOpen
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durShort } }
        width: Math.min(300, said.implicitWidth + 28)
        height: said.implicitHeight + 22
        radius: Theme.r(20)
        color: Theme.surfaceContainerHigh
        border.width: 1
        border.color: Theme.withAlpha(Theme.primary, 0.35)
        x: win.left ? momo.x + momo.width - 8 : momo.x - width + 8
        y: Math.max(8, momo.y + momo.height * 0.12 - height / 2)
        StyledText {
            id: said
            anchors.centerIn: parent
            width: Math.min(implicitWidth, 272)
            text: Momo.bubble
            wrapMode: Text.Wrap
            font.pixelSize: 13
            font.weight: Font.Normal
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Momo.hush() }
    }
}

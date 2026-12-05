import QtQuick
import "../config"
import "../services"

// A bar island: a floating pill in "islands" style, flat in "strip" style.
// Children go into a centred row, or a column when the bar is on the left or
// right (Theme.barVertical). Don't anchor children; the island centres them.
Rectangle {
    id: root
    default property alias content: box.data
    property alias spacing: box.spacing
    property int padding: 10
    property bool interactive: false
    property alias hovered: mouse.containsMouse
    readonly property bool vertical: Theme.barVertical
    signal clicked(var mouse)
    signal wheel(var wheel)

    implicitHeight: vertical ? box.implicitHeight + padding * 2 : Theme.islandHeight
    implicitWidth: vertical ? Math.max(Theme.islandHeight, box.implicitWidth + 8) : box.implicitWidth + padding * 2
    radius: Math.min(width, height) / 2 * Theme.barRound     // Settings → Bar → Corner rounding
    color: Settings.islands ? Theme.withAlpha(Theme.surfaceContainer, Theme.panelOpacity) : "transparent"
    border.width: Settings.islands && !Config.o.barBorder ? 1 : 0
    border.color: Theme.withAlpha(Theme.outlineVariant, 0.5)

    Behavior on implicitWidth { enabled: !root.vertical; NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
    Behavior on implicitHeight { enabled: root.vertical; NumberAnimation { duration: Theme.dur(420); easing.type: Easing.OutBack; easing.overshoot: 1.3 } }

    // animated border, same style as the focused window's
    GlowBorder {
        active: Settings.islands && Config.o.barBorder
        radius: root.radius
    }

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theme.colOnSurface
        opacity: !root.interactive ? 0 : mouse.pressed ? Theme.pressOpacity : mouse.containsMouse ? Theme.hoverOpacity : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durShort } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: m => root.clicked(m)
        onWheel: w => root.wheel(w)
    }

    Grid {
        id: box
        anchors.centerIn: parent
        rows: root.vertical ? Math.max(1, box.shown) : 1
        columns: root.vertical ? 1 : Math.max(1, box.shown)
        // parts showing right now (a Grid leaves room for every row it's told about)
        readonly property int shown: [...children].filter(c => c.visible && !String(c).startsWith("QQuickRepeater")).length
        spacing: 8
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
    }
}

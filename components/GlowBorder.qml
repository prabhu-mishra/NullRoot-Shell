import QtQuick
import QtQuick.Shapes
import "../config"

// Animated gradient outline in the wallpaper colours: the same look as the
// focused-window border (Settings → Windows → Focus border). Put it inside
// any item; it fills it. radius follows the item's corners.
Shape {
    id: root
    property real radius: 0
    property real thickness: 1.5
    property bool active: true
    readonly property string style: Config.o.borderStyle
    readonly property bool moving: style === "flow" || style === "comet"

    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    visible: active && width > 0 && height > 0

    property real angle: 0
    NumberAnimation on angle {
        from: 0; to: 360
        loops: Animation.Infinite
        duration: Math.max(2, Config.o.borderSpeed) * 1000
        running: root.visible && root.moving && Theme.animate
    }

    // 5 colour stops around the circle: [colour, position]
    readonly property var stops: {
        const p = Theme.primary, s = Theme.secondary, t = Theme.tertiary
        const dim = Theme.withAlpha(Theme.primary, 0.12)
        switch (style) {
        case "comet": return [[p, 0], [t, 0.14], [dim, 0.4], [dim, 0.86], [p, 1]]
        case "solid": return [[p, 0], [p, 0.25], [p, 0.5], [p, 0.75], [p, 1]]
        }
        return [[p, 0], [t, 0.25], [s, 0.5], [t, 0.75], [p, 1]]       // flow / still
    }

    ShapePath {
        strokeWidth: -1
        fillRule: ShapePath.OddEvenFill
        fillGradient: ConicalGradient {
            centerX: root.width / 2
            centerY: root.height / 2
            angle: root.angle
            GradientStop { position: root.stops[0][1]; color: root.stops[0][0] }
            GradientStop { position: root.stops[1][1]; color: root.stops[1][0] }
            GradientStop { position: root.stops[2][1]; color: root.stops[2][0] }
            GradientStop { position: root.stops[3][1]; color: root.stops[3][0] }
            GradientStop { position: root.stops[4][1]; color: root.stops[4][0] }
        }
        // a ring: the outer rounded rectangle minus the inner one
        PathRectangle { x: 0; y: 0; width: root.width; height: root.height; radius: root.radius }
        PathRectangle {
            x: root.thickness; y: root.thickness
            width: Math.max(0, root.width - 2 * root.thickness)
            height: Math.max(0, root.height - 2 * root.thickness)
            radius: Math.max(0, root.radius - root.thickness)
        }
    }
}

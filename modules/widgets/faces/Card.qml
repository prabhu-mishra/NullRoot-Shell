import QtQuick
import "../../../config"

// Translucent M3 surface that desktop widgets sit on. It sizes itself to the
// children that are showing, so a face can keep several looks and hide the
// ones not in use.
Rectangle {
    id: card
    default property alias content: inner.data
    property int padding: 18
    readonly property size shownSize: {
        let w = 0, h = 0
        for (const c of inner.children) {
            // full-size click/scroll areas follow the card; they don't size it
            if (!c.visible || String(c).startsWith("QQuickMouseArea")) continue
            w = Math.max(w, c.x + c.width)
            h = Math.max(h, c.y + c.height)
        }
        return Qt.size(w, h)
    }
    implicitWidth: shownSize.width + padding * 2
    implicitHeight: shownSize.height + padding * 2
    radius: Theme.radiusXL
    color: Theme.withAlpha(Theme.surfaceContainer, Theme.panelOpacity * 0.92)
    border.width: 1
    border.color: Theme.withAlpha(Theme.outlineVariant, 0.45)
    Item { id: inner; x: parent.padding; y: parent.padding; width: card.shownSize.width; height: card.shownSize.height }
}

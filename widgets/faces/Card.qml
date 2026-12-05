import QtQuick
import "../../config"

// Translucent M3 surface that desktop widgets sit on.
Rectangle {
    default property alias content: inner.data
    property int padding: 18
    implicitWidth: inner.childrenRect.width + padding * 2
    implicitHeight: inner.childrenRect.height + padding * 2
    radius: Theme.radiusXL
    color: Theme.withAlpha(Theme.surfaceContainer, Theme.panelOpacity * 0.92)
    border.width: 1
    border.color: Theme.withAlpha(Theme.outlineVariant, 0.45)
    Item { id: inner; x: parent.padding; y: parent.padding; width: childrenRect.width; height: childrenRect.height }
}

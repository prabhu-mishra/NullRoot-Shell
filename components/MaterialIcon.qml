import QtQuick
import "../config"

// Material Symbols Rounded glyph rendered by ligature name, e.g. "wifi".
Text {
    property real fill: 0          // 0 = outlined, 1 = filled
    property int size: Theme.iconSize
    font.family: Theme.iconFamily
    font.pixelSize: size
    font.variableAxes: { "FILL": fill, "wght": 400, "GRAD": 0, "opsz": 24 }
    color: Theme.colOnSurface
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
    renderType: Text.NativeRendering
    Behavior on fill { NumberAnimation { duration: Theme.durShort } }
}

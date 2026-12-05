import QtQuick
import QtQuick.Controls
import "../config"

// Filled M3 text field.
TextField {
    id: root
    implicitHeight: 44
    color: Theme.colOnSurface
    placeholderTextColor: Theme.colOnSurfaceVariant
    selectionColor: Theme.primary
    selectedTextColor: Theme.colOnPrimary
    font.family: Theme.fontFamily
    font.pixelSize: 14
    leftPadding: 16; rightPadding: 16
    verticalAlignment: TextInput.AlignVCenter
    background: Rectangle {
        radius: Theme.r(14)
        color: Theme.surfaceContainerHighest
        border.width: root.activeFocus ? 2 : 0
        border.color: Theme.primary
    }
}

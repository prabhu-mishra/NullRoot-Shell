import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../config"
import "../../components"
import "../../services"

// The lock screen without locking (Settings → Lock screen), to see it and to
// arrange its widgets (Edit layout). Close with the button or Esc.
PanelWindow {
    id: win
    visible: Ui.lockPreview && !LockState.locked
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nullroot-lock-preview"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "black"

    // closes by itself after a minute, unless you're arranging it
    Timer { running: win.visible && !Ui.lockEdit; interval: 60000; onTriggered: Ui.lockPreview = false }
    onVisibleChanged: if (!visible) Ui.lockEdit = false

    Loader {
        anchors.fill: parent
        active: win.visible
        sourceComponent: LockSurface {}
    }
    Shortcut { sequence: "Escape"; context: Qt.ApplicationShortcut; enabled: win.visible; onActivated: Ui.lockPreview = false }

    // top: what this is, and in edit mode what you can add
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 18
        spacing: 10
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: row.implicitWidth + 28; height: 44; radius: 22
            color: Theme.surfaceContainerHighest
            Row {
                id: row
                anchors.centerIn: parent
                spacing: 10
                MaterialIcon { text: Ui.lockEdit ? "edit" : "visibility"; size: 18; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Ui.lockEdit ? "Drag widgets anywhere · −/+ size · style · delete" : "Preview, not locked"
                    color: Theme.colOnSurface; font.pixelSize: 13
                }
                Chip { size: 30; icon: "add"; text: "Add widget"; visible: Ui.lockEdit; selected: addBox.visible; onClicked: addBox.visible = !addBox.visible }
                Chip { size: 30; icon: Ui.lockEdit ? "check" : "edit"; text: Ui.lockEdit ? "Done" : "Edit layout"; onClicked: { Ui.lockEdit = !Ui.lockEdit; addBox.visible = false } }
                Chip { size: 30; icon: "close"; text: "Close"; filled: true; onClicked: Ui.lockPreview = false }
            }
        }
        Rectangle {
            id: addBox
            visible: false
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(620, win.width - 80); height: addFlow.implicitHeight + 24
            radius: Theme.r(24)
            color: Theme.surfaceContainerHigh
            Flow {
                id: addFlow
                x: 12; y: 12; width: parent.width - 24
                spacing: 6
                Repeater {
                    model: Widgets.lockKinds.filter(t => !(Config.o.lockWidgets ?? []).some(w => w.type === t))
                    Chip { required property string modelData; size: 32; icon: Widgets.kind(modelData)?.icon ?? "widgets"; text: Widgets.kind(modelData)?.name ?? modelData
                           onClicked: Widgets.lockAdd(modelData) }
                }
                StyledText { visible: addFlow.children.length <= 2; text: "Everything is already on it."; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
            }
        }
    }
}

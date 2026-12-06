import QtQuick
import "../../config"
import "../../components"

// Back arrow, title and an on/off switch for a control-centre page.
Item {
    id: root
    property string title: ""
    property bool checked: false
    property bool busy: false
    property bool canRefresh: true
    property bool hasSwitch: true
    signal back()
    signal toggled(bool on)
    signal refresh()
    implicitHeight: 48

    IconButton { id: backBtn; anchors.verticalCenter: parent.verticalCenter; icon: "arrow_back"; onClicked: root.back() }
    StyledText {
        anchors { left: backBtn.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
        text: root.title
        font.pixelSize: 20; font.weight: Font.DemiBold
    }
    Row {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 8
        IconButton {
            anchors.verticalCenter: parent.verticalCenter
            icon: "refresh"
            visible: (root.checked || !root.hasSwitch) && root.canRefresh
            onClicked: root.refresh()
            RotationAnimation on rotation { running: root.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
        }
        M3Switch { visible: root.hasSwitch; anchors.verticalCenter: parent.verticalCenter; checked: root.checked; onToggled: on => root.toggled(on) }
    }
}

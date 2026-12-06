import QtQuick
import QtQuick.Controls
import "../../config"
import "../../components"
import "../../services"

// Wi-Fi networks: tap to join, password asked inline for new secured ones.
Item {
    id: root
    signal back()
    property string asking: ""            // ssid whose password field is open
    onVisibleChanged: if (visible) { asking = ""; Net.error = ""; Net.scan() }

    PageHeader {
        id: header
        width: parent.width
        title: "Wi-Fi"
        checked: Net.wifiEnabled
        busy: Net.scanning
        onBack: root.back()
        onToggled: on => { Net.setWifi(on); if (on) Net.scan() }
        onRefresh: Net.scan()
    }

    StyledText {
        id: errorText
        anchors { top: header.bottom; left: parent.left; right: parent.right; margins: 8 }
        visible: Net.error !== ""
        text: Net.error
        wrapMode: Text.Wrap
        color: Theme.errorColor
    }

    ListView {
        id: list
        anchors { top: errorText.visible ? errorText.bottom : header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; topMargin: 8 }
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: Net.wifiEnabled ? Net.networks : []
        header: ListRow {
            width: ListView.view.width
            icon: "speed"
            title: "Speed test"
            sub: SpeedTest.running ? "Testing…" : SpeedTest.last
                 ? "Last: ↓ " + Math.round(SpeedTest.last.download) + "  ↑ " + Math.round(SpeedTest.last.upload) + " Mbps · " + Math.round(SpeedTest.last.ping) + " ms"
                 : "Check your download and upload speed"
            trailing: "chevron_right"
            onClicked: Ui.ccPage = "speedtest"
            onTrailingClicked: Ui.ccPage = "speedtest"
        }
        delegate: ListRow {
            id: row
            required property var modelData
            width: ListView.view.width
            icon: Net.signalIcon(modelData.signal)
            title: modelData.ssid
            sub: modelData.active ? "Connected" : Net.connecting === modelData.ssid ? "Connecting…"
               : modelData.known ? "Saved" : modelData.secure ? "Secured" : "Open"
            active: modelData.active
            busy: Net.connecting === modelData.ssid
            trailing: modelData.active ? "link_off" : modelData.secure && !modelData.known ? "lock" : ""
            onTrailingClicked: modelData.active ? Net.leave(modelData.ssid) : root.asking = modelData.ssid
            onClicked: {
                if (modelData.active) return
                if (modelData.secure && !modelData.known) root.asking = root.asking === modelData.ssid ? "" : modelData.ssid
                else Net.join(modelData.ssid)
            }

            Row {
                visible: root.asking === row.modelData.ssid
                height: visible ? 52 : 0
                spacing: 8
                TextField {
                    id: pw
                    width: row.width - 20 - 48 - 8
                    height: 44
                    echoMode: TextInput.Password
                    placeholderText: "Password"
                    color: Theme.colOnSurface
                    placeholderTextColor: Theme.colOnSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    leftPadding: 16
                    background: Rectangle {
                        radius: Theme.r(14)
                        color: Theme.surfaceContainerHighest
                        border.width: pw.activeFocus ? 2 : 0
                        border.color: Theme.primary
                    }
                    onVisibleChanged: if (visible) { text = ""; forceActiveFocus() }
                    onAccepted: { Net.join(row.modelData.ssid, text); root.asking = "" }
                }
                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 44; style: "filled"; icon: "arrow_forward"
                    onClicked: { Net.join(row.modelData.ssid, pw.text); root.asking = "" }
                }
            }
        }
    }

    Column {
        anchors.centerIn: parent
        visible: list.count === 0
        spacing: 8
        MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: Net.wifiEnabled ? "wifi_find" : "wifi_off"; size: 40; color: Theme.outline }
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: !Net.wifiEnabled ? "Wi-Fi is off" : Net.scanning ? "Looking for networks…" : "No networks found"
            color: Theme.colOnSurfaceVariant
        }
    }
}

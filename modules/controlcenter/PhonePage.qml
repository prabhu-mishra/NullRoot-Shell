import QtQuick
import QtQuick.Shapes
import "../../config"
import "../../components"
import "../../services"

// Phones and tablets (KDE Connect): battery, ring, send files or the
// clipboard, browse their storage, SMS; pair new ones.
Item {
    id: root
    signal back()
    onVisibleChanged: { Phones.watching = visible; if (visible) Phones.scan() }

    PageHeader {
        id: header
        width: parent.width
        title: "Phones"
        hasSwitch: false
        busy: !Phones.loaded
        onBack: root.back()
        onRefresh: Phones.scan()
    }

    Flickable {
        id: flick
        anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; topMargin: 8 }
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        visible: Phones.available && Phones.devices.length > 0

        Column {
            id: col
            width: parent.width
            spacing: 8

            Repeater {
                model: Phones.paired
                Rectangle {
                    id: card
                    required property var modelData
                    readonly property var d: modelData
                    width: col.width
                    height: cardCol.implicitHeight + 24
                    radius: Theme.r(24)
                    color: d.reachable ? Theme.surfaceContainerHigh : Theme.surfaceContainerLow
                    Column {
                        id: cardCol
                        x: 14; y: 12
                        width: parent.width - 28
                        spacing: 12
                        Row {
                            width: parent.width
                            spacing: 12
                            // battery ring around the device icon
                            Item {
                                width: 48; height: 48
                                Shape {
                                    anchors.fill: parent
                                    visible: card.d.battery >= 0
                                    preferredRendererType: Shape.CurveRenderer
                                    ShapePath {
                                        strokeColor: Theme.surfaceContainerHighest; strokeWidth: 4; fillColor: "transparent"
                                        PathAngleArc { centerX: 24; centerY: 24; radiusX: 21; radiusY: 21; startAngle: 0; sweepAngle: 360 }
                                    }
                                    ShapePath {
                                        strokeColor: card.d.battery <= 15 && !card.d.charging ? Theme.errorColor : Theme.primary
                                        strokeWidth: 4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                                        PathAngleArc { centerX: 24; centerY: 24; radiusX: 21; radiusY: 21; startAngle: -90; sweepAngle: 3.6 * Math.max(0, card.d.battery) }
                                    }
                                }
                                MaterialIcon { anchors.centerIn: parent; text: Phones.icon(card.d); size: 22; fill: 1
                                               color: card.d.reachable ? Theme.primary : Theme.outline }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 48 - 12 - 40
                                StyledText {
                                    visible: !nameEdit.visible
                                    width: parent.width; text: card.d.name; elide: Text.ElideRight; font.pixelSize: 15; font.weight: Font.DemiBold
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: { nameEdit.text = card.d.name; nameEdit.visible = true; nameEdit.forceActiveFocus() } }
                                }
                                TextBox {
                                    id: nameEdit
                                    visible: false
                                    width: parent.width; implicitHeight: 34
                                    placeholderText: card.d.model
                                    onAccepted: { Phones.rename(card.d.id, text); visible = false }
                                    onActiveFocusChanged: if (!activeFocus) visible = false
                                    Keys.onEscapePressed: visible = false
                                }
                                StyledText {
                                    text: !card.d.reachable ? "Not connected"
                                        : card.d.battery >= 0 ? card.d.battery + "%" + (card.d.charging ? " · charging" : "") + " · connected" : "Connected"
                                    font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant
                                }
                            }
                            IconButton { anchors.verticalCenter: parent.verticalCenter; size: 36; icon: "link_off"; onClicked: Phones.unpair(card.d.id) }
                        }
                        Flow {
                            visible: card.d.reachable
                            width: parent.width
                            spacing: 6
                            Chip { size: 32; icon: "ring_volume"; text: "Ring"; onClicked: Phones.ring(card.d.id) }
                            Chip { size: 32; icon: "upload_file"; text: "Send file"; onClicked: { Ui.close(); Phones.pickAndSend(card.d.id) } }
                            Chip { size: 32; icon: "content_paste_go"; text: "Send clipboard"; onClicked: Phones.sendClipboard(card.d.id) }
                            Chip { size: 32; icon: "folder_open"; text: "Files"; onClicked: { Ui.close(); Phones.browse(card.d.id) } }
                            Chip { size: 32; icon: "sms"; text: "SMS"; visible: card.d.type === "phone"; onClicked: { Ui.close(); Phones.sms() } }
                        }
                    }
                }
            }

            StyledText {
                visible: Phones.nearby.length > 0
                text: "Nearby · tap to pair"
                leftPadding: 8; topPadding: 6
                font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary
            }
            Repeater {
                model: Phones.nearby
                ListRow {
                    required property var modelData
                    width: col.width
                    icon: Phones.icon(modelData)
                    title: modelData.name
                    sub: "Tap, then accept on the device"
                    onClicked: Phones.pair(modelData.id)
                }
            }
        }
    }

    // nothing yet: install, or how to connect
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 20
        width: parent.width - 40
        visible: !flick.visible
        spacing: 10
        MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: "phonelink_ring"; size: 44; color: Theme.outline }
        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: !Phones.available ? "KDE Connect isn't installed."
                : "Install the KDE Connect app on your phone or tablet, join the same Wi-Fi, and it shows up here to pair."
            color: Theme.colOnSurfaceVariant
        }
        Chip { anchors.horizontalCenter: parent.horizontalCenter; visible: !Phones.available; filled: true; icon: "download"; text: "Install KDE Connect"; onClicked: { Ui.close(); Phones.install() } }
    }
}

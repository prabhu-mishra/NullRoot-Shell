import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// Your phone (KDE Connect): battery, and buttons to ring it, send a file or
// the clipboard, browse it, or text.
Card {
    id: root
    property string style: "card"
    padding: 16
    readonly property var d: Phones.main
    Timer { interval: 60000; repeat: true; running: true; triggeredOnStart: true; onTriggered: Phones.refresh() }

    Column {
        spacing: 12
        Row {
            spacing: 14
            Item {
                width: 74; height: 74
                WavyCircle { anchors.fill: parent; thickness: 7; amplitude: 1.8; value: Math.max(0, root.d?.battery ?? 0) / 100; wavy: root.d?.charging ?? false
                    color: (root.d?.battery ?? 100) <= 15 && !(root.d?.charging ?? false) ? Theme.errorColor : Theme.primary }
                MaterialIcon { anchors.centerIn: parent; text: Phones.icon(root.d); fill: 1; size: 28; color: root.d ? Theme.primary : Theme.colOnSurfaceVariant }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                StyledText { text: root.d ? root.d.name : !Phones.available ? "KDE Connect isn't installed" : Phones.paired.length ? "Phone is away" : "No phone yet"; font.pixelSize: 16; font.weight: Font.Bold }
                StyledText {
                    text: root.d ? ((root.d.battery >= 0 ? root.d.battery + "%" : "") + (root.d.charging ? " · charging" : "") + " · connected")
                        : !Phones.available ? "Install it to link your phone" : Phones.paired.length ? "Not on this Wi-Fi right now" : "Pair one in Control centre → Phones"
                    font.pixelSize: 12; color: Theme.colOnSurfaceVariant
                }
            }
        }
        Row {
            visible: !!root.d
            spacing: 6
            Repeater {
                model: [
                    { i: "ring_volume", t: "Ring", a: () => Phones.ring(root.d.id) },
                    { i: "upload_file", t: "File", a: () => Phones.pickAndSend(root.d.id) },
                    { i: "content_paste", t: "Clipboard", a: () => Phones.sendClipboard(root.d.id) },
                    { i: "folder_open", t: "Browse", a: () => Phones.browse(root.d.id) },
                    { i: "sms", t: "SMS", a: () => Phones.sms() }
                ]
                Column {
                    required property var modelData
                    spacing: 4
                    IconButton { anchors.horizontalCenter: parent.horizontalCenter; size: 44; style: "tonal"; icon: modelData.i; onClicked: modelData.a() }
                    StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; font.pixelSize: 10; color: Theme.colOnSurfaceVariant }
                }
            }
        }
        Chip { visible: !Phones.available; size: 32; icon: "download"; text: "Install KDE Connect"; filled: true; onClicked: Phones.install() }
    }
}

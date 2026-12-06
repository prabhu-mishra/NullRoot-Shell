import QtQuick
import "../../config"
import "../../components"
import "../../services"

// Listening ports (services/Ports.qml): dev servers first, each with its
// project, command and port. Open it, open it on your phone (QR), copy the
// link, open the project, stop it. Free a port by number.
Item {
    id: root
    signal back()
    onVisibleChanged: { Ports.watching = visible; if (visible) Ports.refresh() }

    function ago(s) {
        return s < 0 ? "" : s < 60 ? "just started" : s < 3600 ? Math.round(s / 60) + " min" : s < 86400 ? Math.round(s / 3600) + " h" : Math.round(s / 86400) + " days"
    }

    PageHeader {
        id: header
        width: parent.width
        title: "Ports"
        hasSwitch: false
        busy: !Ports.loaded
        onBack: root.back()
        onRefresh: Ports.refresh()
    }

    Flickable {
        anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; topMargin: 8 }
        contentHeight: col.implicitHeight + 16
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: parent.width
            spacing: 8

            Rectangle {
                visible: Ports.msg !== ""
                width: col.width; height: msgText.implicitHeight + 20
                radius: Theme.r(16)
                color: Ports.msgOk ? Theme.secondaryContainer : Theme.errorContainer
                StyledText {
                    id: msgText
                    x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter
                    text: Ports.msg; wrapMode: Text.Wrap; font.pixelSize: 12
                    color: Ports.msgOk ? Theme.colOnSecondaryContainer : Theme.colOnErrorContainer
                }
            }

            // free a port by number
            Row {
                width: col.width
                spacing: 6
                TextBox {
                    id: portBox
                    width: parent.width - freeBtn.width - 6
                    placeholderText: "Port in use? Type it, like 3000"
                    inputMethodHints: Qt.ImhDigitsOnly
                    validator: IntValidator { bottom: 1; top: 65535 }
                    onAccepted: freeBtn.clicked()
                }
                Chip { id: freeBtn; anchors.verticalCenter: parent.verticalCenter; size: 36; icon: "block"; text: "Free it"
                       onClicked: if (portBox.text) { Ports.free(portBox.text); portBox.text = "" } }
            }

            StyledText {
                text: Ports.dev.length ? "Running" : ""
                visible: Ports.dev.length > 0
                leftPadding: 8; topPadding: 4
                font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary
            }
            Repeater {
                model: Ports.dev
                Rectangle {
                    id: card
                    required property var modelData
                    readonly property var p: modelData
                    property bool sure: false
                    width: col.width
                    height: cardCol.implicitHeight + 24
                    radius: Theme.r(24)
                    color: Theme.surfaceContainerHigh
                    Timer { id: sureTimer; interval: 3000; onTriggered: card.sure = false }

                    Column {
                        id: cardCol
                        x: 14; y: 12
                        width: parent.width - 28
                        spacing: 10
                        Row {
                            width: parent.width
                            spacing: 12
                            Rectangle {
                                width: 52; height: 44; radius: 14
                                color: Theme.primaryContainer
                                StyledText {
                                    anchors.centerIn: parent
                                    text: card.p.port
                                    font.pixelSize: card.p.port > 9999 ? 13 : 15; font.weight: Font.Bold
                                    font.features: { "tnum": 1 }
                                    color: Theme.colOnPrimaryContainer
                                }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 52 - 12
                                StyledText { width: parent.width; text: card.p.label; elide: Text.ElideRight; font.pixelSize: 15; font.weight: Font.DemiBold }
                                StyledText {
                                    width: parent.width; elide: Text.ElideMiddle
                                    text: card.p.cmd + (card.p.age >= 0 ? "  ·  " + root.ago(card.p.age) : "")
                                    font.pixelSize: 11; color: Theme.colOnSurfaceVariant
                                }
                                StyledText {
                                    width: parent.width
                                    text: card.p.lan ? "Open to your network" + (card.p.lanUrl ? ": " + card.p.lanUrl.replace("http://", "") : "") : "Only this PC"
                                    font.pixelSize: 11; color: card.p.lan ? Theme.tertiary : Theme.colOnSurfaceVariant
                                }
                            }
                        }
                        Flow {
                            width: parent.width
                            spacing: 6
                            Chip { size: 32; icon: "open_in_browser"; text: "Open"; filled: true; onClicked: { Ui.close(); Ports.open(card.p.url) } }
                            Chip { size: 32; icon: "qr_code_2"; text: "On phone"; visible: card.p.lanUrl !== "" && Ports.canQr; selected: Ports.qrFor === card.p.lanUrl; onClicked: Ports.qr(card.p.lanUrl) }
                            Chip { size: 32; icon: "content_copy"; text: "Copy link"; onClicked: Ports.copy(card.p.lanUrl || card.p.url) }
                            Chip { size: 32; icon: "code"; text: "Project"; visible: card.p.project !== ""; onClicked: { Ui.close(); Ports.editor(card.p.cwd) } }
                            Chip {
                                size: 32; icon: card.sure ? "dangerous" : "stop_circle"
                                text: card.sure ? "Force stop" : "Stop"
                                filled: card.sure
                                onClicked: {
                                    if (card.sure) Ports.kill(card.p.pid)
                                    else { Ports.stop(card.p.pid); card.sure = true; sureTimer.restart() }
                                }
                            }
                        }
                        // scan to open it on your phone
                        Rectangle {
                            visible: Ports.qrFor !== "" && Ports.qrFor === card.p.lanUrl
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 176; height: 176; radius: Theme.r(18)
                            color: "white"
                            Image {
                                anchors.centerIn: parent
                                width: 160; height: 160
                                source: parent.visible && Ports.qrPng ? "file://" + Ports.qrPng + "?" + Ports.qrStamp : ""
                                cache: false; smooth: false
                                fillMode: Image.PreserveAspectFit
                            }
                        }
                    }
                }
            }
            Column {
                visible: Ports.loaded && Ports.dev.length === 0
                width: col.width
                spacing: 6
                topPadding: 16; bottomPadding: 10
                MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: "lan"; size: 40; color: Theme.outline }
                StyledText {
                    width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap
                    text: "No dev servers running. Start one (npm run dev, python -m http.server…) and it shows up here."
                    font.pixelSize: 12; color: Theme.colOnSurfaceVariant
                }
            }

            // everything else of yours that listens (apps, not projects)
            StyledText {
                visible: Ports.other.length > 0
                text: "Apps"
                leftPadding: 8; topPadding: 6
                font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary
            }
            Repeater {
                model: Ports.other
                ListRow {
                    required property var modelData
                    width: col.width
                    icon: "settings_ethernet"
                    title: modelData.label + "  ·  " + modelData.port
                    sub: (modelData.lan ? "Open to your network" : "Only this PC") + "  ·  " + modelData.cmd
                    onClicked: Ports.copy(modelData.url)
                }
            }
        }
    }
}

import QtQuick
import "../../config"
import "../../components"
import "../../services"

// Android devices over ADB (services/Android.qml): mirror and record with
// scrcpy, install APKs (pick or drop them on a phone), screenshots, logcat,
// a shell, USB → Wi-Fi, wireless pairing, emulators.
Item {
    id: root
    signal back()
    onVisibleChanged: { Android.watching = visible; if (visible) Android.refresh() }

    PageHeader {
        id: header
        width: parent.width
        title: "Android"
        hasSwitch: false
        busy: !Android.loaded || Android.busy !== ""
        onBack: root.back()
        onRefresh: Android.refresh()
    }

    // nothing to work with yet
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 20
        width: parent.width - 40
        visible: Android.loaded && !Android.available
        spacing: 10
        MaterialIcon { anchors.horizontalCenter: parent.horizontalCenter; text: "adb"; size: 44; color: Theme.outline }
        StyledText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "ADB isn't installed. NullRoot installs adb, scrcpy (to mirror the screen) and qrencode (to pair with a QR code)."
            color: Theme.colOnSurfaceVariant
        }
        Chip { anchors.horizontalCenter: parent.horizontalCenter; filled: true; icon: "download"; text: "Install"; onClicked: { Ui.close(); Android.installTools() } }
    }

    Flickable {
        anchors { top: header.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; topMargin: 8 }
        visible: Android.available
        contentHeight: col.implicitHeight + 16
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: parent.width
            spacing: 8

            // what just happened
            Rectangle {
                visible: Android.msg !== ""
                width: col.width; height: msgText.implicitHeight + 20
                radius: Theme.r(16)
                color: Android.msgOk ? Theme.secondaryContainer : Theme.errorContainer
                StyledText {
                    id: msgText
                    x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter
                    text: Android.msg; wrapMode: Text.Wrap; font.pixelSize: 12
                    color: Android.msgOk ? Theme.colOnSecondaryContainer : Theme.colOnErrorContainer
                }
            }
            StyledText {
                visible: !Android.scrcpy
                width: col.width; wrapMode: Text.Wrap; leftPadding: 8
                text: "Install scrcpy to mirror and record the screen: sudo pacman -S scrcpy"
                font.pixelSize: 11; color: Theme.colOnSurfaceVariant
            }

            // devices
            Repeater {
                model: Android.devices
                Rectangle {
                    id: card
                    required property var modelData
                    readonly property var d: modelData
                    readonly property bool ready: d.state === "device"
                    width: col.width
                    height: cardCol.implicitHeight + 24
                    radius: Theme.r(24)
                    color: drop.containsDrag ? Theme.primaryContainer : ready ? Theme.surfaceContainerHigh : Theme.surfaceContainerLow
                    border.width: drop.containsDrag ? 2 : 0
                    border.color: Theme.primary

                    // drop APKs on a phone to install them
                    DropArea {
                        id: drop
                        anchors.fill: parent
                        enabled: card.ready
                        onDropped: e => {
                            const apks = (e.urls ?? []).map(u => decodeURIComponent(String(u).replace(/^file:\/\//, ""))).filter(f => f.toLowerCase().endsWith(".apk"))
                            Android.install(card.d.serial, apks)
                        }
                    }

                    Column {
                        id: cardCol
                        x: 14; y: 12
                        width: parent.width - 28
                        spacing: 12
                        Row {
                            width: parent.width
                            spacing: 12
                            Rectangle {
                                width: 44; height: 44; radius: 22
                                color: card.ready ? Theme.primaryContainer : Theme.surfaceContainerHighest
                                MaterialIcon {
                                    anchors.centerIn: parent
                                    text: card.d.kind === "emulator" ? "devices" : card.d.kind === "wifi" ? "phonelink_ring" : "phone_android"
                                    fill: 1; size: 22
                                    color: card.ready ? Theme.colOnPrimaryContainer : Theme.outline
                                }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 44 - 12 - 40
                                StyledText { width: parent.width; text: (card.d.maker && !card.d.name.startsWith(card.d.maker) ? card.d.maker + " " : "") + card.d.name; elide: Text.ElideRight; font.pixelSize: 15; font.weight: Font.DemiBold }
                                StyledText {
                                    width: parent.width; elide: Text.ElideRight
                                    font.pixelSize: 12; color: card.ready ? Theme.colOnSurfaceVariant : Theme.errorColor
                                    text: card.d.state === "unauthorized" ? "Allow USB debugging on the phone (tick “Always allow”)"
                                        : card.d.state === "offline" ? "Offline. Unplug and plug it back in."
                                        : ["Android " + card.d.android,
                                           card.d.kind === "emulator" ? "Emulator" : card.d.kind === "wifi" ? "Wi-Fi" : "USB",
                                           card.d.battery >= 0 ? card.d.battery + "%" + (card.d.charging ? " charging" : "") : ""].filter(x => x).join("  ·  ")
                                }
                            }
                            IconButton {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: card.d.kind === "wifi"
                                size: 36; icon: "link_off"
                                onClicked: Android.disconnect(card.d.serial)
                            }
                        }
                        Flow {
                            visible: card.ready
                            width: parent.width
                            spacing: 6
                            Chip { size: 32; icon: "cast"; text: "Mirror"; visible: Android.scrcpy !== ""; onClicked: { Ui.close(); Android.mirror(card.d.serial, false) } }
                            Chip { size: 32; icon: "screen_record"; text: "Record"; visible: Android.scrcpy !== ""; onClicked: { Ui.close(); Android.mirror(card.d.serial, true) } }
                            Chip { size: 32; icon: "screenshot_monitor"; text: "Screenshot"; onClicked: Android.shot(card.d.serial) }
                            Chip { size: 32; icon: "install_mobile"; text: "Install APK"; onClicked: { Ui.close(); Android.pickApk(card.d.serial) } }
                            Chip { size: 32; icon: "bug_report"; text: "Logcat"; onClicked: { Ui.close(); Android.logcat(card.d.serial) } }
                            Chip { size: 32; icon: "terminal"; text: "Shell"; onClicked: { Ui.close(); Android.shell(card.d.serial) } }
                            Chip { size: 32; icon: "wifi"; text: "Go wireless"; visible: card.d.kind === "usb"; onClicked: Android.wireless(card.d.serial) }
                        }
                    }
                }
            }
            StyledText {
                visible: Android.loaded && Android.devices.length === 0
                width: col.width; wrapMode: Text.Wrap; leftPadding: 8; topPadding: 4
                text: "No devices. Plug a phone in with USB (Developer options → USB debugging on), or pair it over Wi-Fi below."
                font.pixelSize: 12; color: Theme.colOnSurfaceVariant
            }

            // emulators
            StyledText {
                visible: Android.avds.length > 0
                text: "Emulators"; leftPadding: 8; topPadding: 6
                font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary
            }
            Repeater {
                model: Android.avds
                ListRow {
                    required property string modelData
                    width: col.width
                    icon: "devices"
                    title: modelData.replace(/_/g, " ")
                    sub: "Tap to start"
                    onClicked: Android.emulator(modelData)
                }
            }

            // wireless debugging
            StyledText {
                text: "Pair over Wi-Fi"; leftPadding: 8; topPadding: 6
                font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.primary
            }
            Rectangle {
                width: col.width
                height: pairCol.implicitHeight + 24
                radius: Theme.r(24)
                color: Theme.surfaceContainerHigh
                Column {
                    id: pairCol
                    x: 14; y: 12
                    width: parent.width - 28
                    spacing: 8
                    // QR: the quickest way
                    Row {
                        visible: !Android.qrWaiting
                        width: parent.width
                        spacing: 10
                        StyledText {
                            width: parent.width - qrBtn.width - 10; wrapMode: Text.Wrap
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Quickest: show a QR code and scan it from Developer options → Wireless debugging → Pair device with QR code. Same Wi-Fi as this PC."
                            font.pixelSize: 11; color: Theme.colOnSurfaceVariant
                        }
                        Chip { id: qrBtn; anchors.verticalCenter: parent.verticalCenter; size: 36; icon: "qr_code_2"; text: "QR code"; filled: true; onClicked: Android.startQr() }
                    }
                    Column {
                        visible: Android.qrWaiting
                        width: parent.width
                        spacing: 8
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 196; height: 196; radius: Theme.r(20)
                            color: "white"
                            Image {
                                anchors.centerIn: parent
                                width: 180; height: 180
                                source: Android.qrPng ? "file://" + Android.qrPng + "?" + Android.qrStamp : ""
                                cache: false
                                smooth: false
                                fillMode: Image.PreserveAspectFit
                            }
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 8
                            WavyCircle { width: 20; height: 20; indeterminate: true; thickness: 3; amplitude: 0.8; anchors.verticalCenter: parent.verticalCenter }
                            StyledText { text: "Waiting for your phone to scan it…"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            Chip { size: 30; icon: "close"; text: "Cancel"; onClicked: Android.cancelQr() }
                        }
                    }
                    Rectangle { width: parent.width; height: 1; color: Theme.outlineVariant; opacity: 0.6 }
                    StyledText {
                        width: parent.width; wrapMode: Text.Wrap
                        text: "Or with a code: Wireless debugging → Pair device with pairing code."
                        font.pixelSize: 11; color: Theme.colOnSurfaceVariant
                    }
                    Row {
                        width: parent.width
                        spacing: 6
                        TextBox { id: pairAddr; width: parent.width - pairCode.width - pairBtn.width - 12; placeholderText: "IP:port, like 192.168.1.5:37123" }
                        TextBox { id: pairCode; width: 90; placeholderText: "Code" }
                        Chip { id: pairBtn; anchors.verticalCenter: parent.verticalCenter; size: 36; icon: "link"; text: "Pair"; filled: true
                               onClicked: if (pairAddr.text && pairCode.text) Android.pair(pairAddr.text, pairCode.text) }
                    }
                    StyledText {
                        width: parent.width; wrapMode: Text.Wrap
                        text: "Then connect with the IP:port shown on the Wireless debugging screen itself:"
                        font.pixelSize: 11; color: Theme.colOnSurfaceVariant
                    }
                    Row {
                        width: parent.width
                        spacing: 6
                        TextBox { id: connAddr; width: parent.width - connBtn.width - 6; placeholderText: "IP:port, like 192.168.1.5:41235"; onAccepted: connBtn.clicked() }
                        Chip { id: connBtn; anchors.verticalCenter: parent.verticalCenter; size: 36; icon: "phonelink"; text: "Connect"
                               onClicked: if (connAddr.text) Android.connect(connAddr.text) }
                    }
                }
            }
        }
    }
}

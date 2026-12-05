import QtQuick
import "../config"
import "../components"
import "../services"

// Speed test: download and upload dials, ping and jitter, last results.
Item {
    id: root
    signal back()

    readonly property string status: {
        switch (SpeedTest.phase) {
        case "ping": return "Measuring ping…"
        case "download": return "Testing download…"
        case "upload": return "Testing upload…"
        case "done": return "Done · Cloudflare " + SpeedTest.server
        case "error": return SpeedTest.error
        }
        return SpeedTest.last ? "Last test " + Qt.formatDateTime(new Date(SpeedTest.last.at * 1000), "ddd h:mm AP") : "Tests against Cloudflare's nearest server. Uses about 100–300 MB."
    }
    // before a test, the dials show the last result
    readonly property bool fresh: SpeedTest.phase !== "idle"
    readonly property real down: fresh ? SpeedTest.download : (SpeedTest.last?.download ?? 0)
    readonly property real up: fresh ? SpeedTest.upload : (SpeedTest.last?.upload ?? 0)
    readonly property real ping: fresh ? SpeedTest.ping : (SpeedTest.last?.ping ?? 0)
    readonly property real jitter: fresh ? SpeedTest.jitter : (SpeedTest.last?.jitter ?? 0)
    readonly property string server: fresh ? SpeedTest.server : (SpeedTest.last?.server ?? "")

    PageHeader {
        id: header
        width: parent.width
        title: "Speed test"
        hasSwitch: false
        canRefresh: false
        onBack: root.back()
    }

    Flickable {
        anchors { top: header.bottom; topMargin: 8; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: col.implicitHeight + 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: parent.width
            spacing: 12

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 16
                SpeedDial {
                    value: root.down
                    label: "Download"; icon: "arrow_downward"
                    active: SpeedTest.phase === "download"
                }
                SpeedDial {
                    value: root.up
                    label: "Upload"; icon: "arrow_upward"
                    accent: Theme.tertiary
                    active: SpeedTest.phase === "upload"
                }
            }

            // status + progress of the running phase
            Column {
                width: parent.width
                spacing: 6
                StyledText {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: root.status
                    font.pixelSize: 12; font.weight: Font.Normal
                    color: SpeedTest.phase === "error" ? Theme.errorColor : Theme.colOnSurfaceVariant
                }
                Rectangle {
                    visible: SpeedTest.running
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.width * 0.6; height: 4; radius: 2
                    color: Theme.surfaceContainerHighest
                    Rectangle {
                        height: parent.height; radius: 2
                        width: parent.width * (SpeedTest.phase === "ping" ? 0.05 : SpeedTest.progress)
                        color: SpeedTest.phase === "upload" ? Theme.tertiary : Theme.primary
                        Behavior on width { NumberAnimation { duration: 240 } }
                    }
                }
            }

            // ping, jitter, server
            Row {
                width: parent.width
                spacing: 8
                Repeater {
                    model: [
                        { icon: "speed", label: "Ping", value: root.ping ? Math.round(root.ping) + " ms" : "–" },
                        { icon: "earthquake", label: "Jitter", value: root.ping ? root.jitter.toFixed(1) + " ms" : "–" },
                        { icon: "dns", label: "Server", value: root.server || "–" }
                    ]
                    Rectangle {
                        required property var modelData
                        width: (col.width - 16) / 3; height: 64
                        radius: Theme.r(18)
                        color: Theme.surfaceContainerHigh
                        Column {
                            anchors.centerIn: parent
                            spacing: 2
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 4
                                MaterialIcon { text: modelData.icon; size: 15; color: Theme.colOnSurfaceVariant }
                                StyledText { text: modelData.label; font.pixelSize: 11; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant }
                            }
                            StyledText { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.value; font.pixelSize: 16; font.weight: Font.DemiBold }
                        }
                    }
                }
            }

            // start / stop
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 200; height: 52
                radius: startMouse.pressed ? Theme.r(14) : 26
                Behavior on radius { NumberAnimation { duration: Theme.dur(250); easing.type: Easing.OutBack } }
                color: SpeedTest.running ? Theme.surfaceContainerHighest : Theme.primary
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    MaterialIcon { text: SpeedTest.running ? "stop" : SpeedTest.phase === "done" ? "replay" : "play_arrow"; fill: 1; color: SpeedTest.running ? Theme.colOnSurface : Theme.colOnPrimary }
                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: SpeedTest.running ? "Stop" : SpeedTest.phase === "done" ? "Test again" : "Start test"
                        font.pixelSize: 15; font.weight: Font.DemiBold
                        color: SpeedTest.running ? Theme.colOnSurface : Theme.colOnPrimary
                    }
                }
                MouseArea { id: startMouse; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: SpeedTest.running ? SpeedTest.stop() : SpeedTest.start() }
            }

            // earlier results
            StyledText {
                visible: SpeedTest.history.length > 0
                leftPadding: 8; topPadding: 4
                text: "Earlier"
                font.pixelSize: 13; font.weight: Font.DemiBold
                color: Theme.primary
            }
            Repeater {
                model: SpeedTest.history.slice(0, 5)
                Item {
                    required property var modelData
                    width: col.width; height: 32
                    StyledText {
                        x: 8; anchors.verticalCenter: parent.verticalCenter
                        text: Qt.formatDateTime(new Date(modelData.at * 1000), "ddd d MMM, h:mm AP")
                        font.pixelSize: 12; font.weight: Font.Normal; color: Theme.colOnSurfaceVariant
                    }
                    StyledText {
                        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                        text: "↓ " + Math.round(modelData.download) + "   ↑ " + Math.round(modelData.upload) + " Mbps   " + Math.round(modelData.ping) + " ms"
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}

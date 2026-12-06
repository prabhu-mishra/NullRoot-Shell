import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../../../config"
import "../../../components"
import "../../../services"

// You: your picture (~/.face, or the one your login screen uses), your name,
// a greeting for the time of day, how long the computer's been on.
// card: on a card · minimal: big greeting on the wallpaper.
Card {
    id: root
    property string style: "card"
    padding: style === "minimal" ? 0 : 18
    color: style === "minimal" ? "transparent" : Theme.withAlpha(Theme.surfaceContainer, Theme.panelOpacity * 0.92)
    border.width: style === "minimal" ? 0 : 1
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property int hr: clock.date.getHours()
    readonly property string greet: hr < 5 ? "Still up" : hr < 12 ? "Good morning" : hr < 17 ? "Good afternoon" : hr < 21 ? "Good evening" : "Good night"
    property string realName: ""
    property string avatar: ""
    readonly property string user: Quickshell.env("USER") ?? ""
    readonly property string name: (realName || user).split(" ")[0]

    Process {
        running: true
        command: ["sh", "-c", 'getent passwd "$USER" | cut -d: -f5 | cut -d, -f1; '
            + 'for f in "$HOME/.face" "$HOME/.face.icon" "/var/lib/AccountsService/icons/$USER"; do [ -r "$f" ] && { echo "$f"; break; }; done']
        stdout: StdioCollector { onStreamFinished: { const l = text.split("\n"); root.realName = (l[0] ?? "").trim(); root.avatar = (l[1] ?? "").trim() } }
    }
    FileView { id: up; path: "/proc/uptime" }
    readonly property string uptime: {
        clock.date
        up.reload()
        const s = Number((up.text() || "0").split(" ")[0]), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60)
        return (h ? h + "h " : "") + m + "m"
    }

    Row {
        spacing: 16
        Item {
            width: root.style === "minimal" ? 0 : 76; height: 76
            visible: root.style !== "minimal"
            M3Shape { anchors.fill: parent; shape: "cookie9"; color: Theme.primaryContainer
                RotationAnimation on rotation { from: 0; to: 360; duration: 60000; loops: Animation.Infinite } }
            Image { id: face; anchors.fill: parent; anchors.margins: 6; source: root.avatar ? "file://" + root.avatar : ""; fillMode: Image.PreserveAspectCrop; visible: false; asynchronous: true }
            Rectangle { id: faceMask; anchors.fill: face; radius: width / 2; visible: false; layer.enabled: true }
            MultiEffect { visible: !!root.avatar && face.status === Image.Ready; anchors.fill: face; source: face; maskEnabled: true; maskSource: faceMask }
            StyledText { visible: !root.avatar || face.status !== Image.Ready; anchors.centerIn: parent; text: root.name.slice(0, 1).toUpperCase(); font.pixelSize: 34; font.weight: Font.Black; color: Theme.colOnPrimaryContainer }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            StyledText { text: root.greet + ","; font.pixelSize: root.style === "minimal" ? 26 : 15; color: root.style === "minimal" ? Theme.colOnSurface : Theme.colOnSurfaceVariant
                style: root.style === "minimal" ? Text.Raised : Text.Normal; styleColor: Theme.withAlpha("black", 0.4) }
            StyledText { text: root.name; font.pixelSize: root.style === "minimal" ? 56 : 26; font.weight: Font.Black; color: Theme.primary
                style: root.style === "minimal" ? Text.Raised : Text.Normal; styleColor: Theme.withAlpha("black", 0.4) }
            StyledText {
                text: Fmt.long(clock.date) + "  ·  up " + root.uptime
                font.pixelSize: 12; color: root.style === "minimal" ? Theme.colOnSurface : Theme.colOnSurfaceVariant
            }
        }
    }
}

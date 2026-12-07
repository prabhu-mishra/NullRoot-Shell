import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../../config"
import "../../components"
import "../../services"
import "../launcher"

// Sound: main volume, pick the output and the microphone, and a mixer with
// a slider for every app playing (each browser video, Spotify, games…).
Item {
    id: root
    signal back()

    PageHeader {
        id: header
        width: parent.width
        title: "Sound"
        canRefresh: false
        checked: !(Audio.sink?.audio?.muted ?? false)
        onBack: root.back()
        onToggled: on => { if (Audio.sink?.audio) Audio.sink.audio.muted = !on }
    }

    Flickable {
        anchors { top: header.bottom; topMargin: 8; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: col.implicitHeight + 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: parent.width
            spacing: 6

            // ── Output ──
            Section { text: "Output" }
            M3Slider {
                width: parent.width
                iconClickable: true
                muted: Audio.sink?.audio?.muted ?? false
                icon: muted ? "volume_off" : (Audio.sink?.audio?.volume ?? 0) < 0.4 ? "volume_down" : "volume_up"
                value: Audio.sink?.audio?.volume ?? 0
                max: Audio.maxVolume
                onMoved: v => Audio.setVolume(Audio.sink, v)
                onIconClicked: Audio.toggleMute(Audio.sink)
            }
            ListRow {
                width: col.width
                icon: "campaign"
                title: "Volume boost"
                sub: Config.o.volumeBoost ? "Up to 150%. Past the mark it's louder but can crackle" : "Let the volume go up to 150% when 100% is too quiet"
                active: Config.o.volumeBoost
                trailing: Config.o.volumeBoost ? "toggle_on" : "toggle_off"
                onClicked: Audio.setBoost(!Config.o.volumeBoost)
                onTrailingClicked: Audio.setBoost(!Config.o.volumeBoost)
            }
            Repeater {
                model: Audio.sinks
                ListRow {
                    required property var modelData
                    width: col.width
                    icon: Audio.deviceIcon(modelData, false)
                    title: Audio.deviceName(modelData)
                    sub: modelData === Audio.sink ? "Playing here" : ""
                    active: modelData === Audio.sink
                    onClicked: Audio.setDefaultSink(modelData)
                }
            }

            // ── Apps ──
            Section { text: "Apps"; gap: 14 }
            StyledText {
                visible: Audio.players.length === 0
                width: parent.width
                leftPadding: 8
                text: "No app is playing sound right now. Play a video or song and it shows up here with its own volume."
                wrapMode: Text.Wrap
                font.weight: Font.Normal
                color: Theme.colOnSurfaceVariant
            }
            Repeater {
                model: Audio.players
                AppMixRow { required property var modelData; node: modelData; width: col.width; outputs: Audio.sinks }
            }

            // ── Microphone ──
            Section { text: "Microphone"; gap: 14 }
            M3Slider {
                width: parent.width
                visible: Audio.source !== null
                iconClickable: true
                accent: Theme.tertiary
                onAccent: Theme.colOnTertiary
                muted: Audio.source?.audio?.muted ?? false
                icon: muted ? "mic_off" : "mic"
                value: Audio.source?.audio?.volume ?? 0
                onMoved: v => Audio.setVolume(Audio.source, v)
                onIconClicked: Audio.toggleMute(Audio.source)
            }
            Repeater {
                model: Audio.sources.length > 1 ? Audio.sources : []
                ListRow {
                    required property var modelData
                    width: col.width
                    icon: Audio.deviceIcon(modelData, true)
                    title: Audio.deviceName(modelData)
                    active: modelData === Audio.source
                    onClicked: Audio.setDefaultSource(modelData)
                }
            }
            Repeater {
                model: Audio.recorders
                AppMixRow { required property var modelData; node: modelData; width: col.width; input: true }
            }
        }
    }

    component Section: StyledText {
        property int gap: 0
        topPadding: gap
        leftPadding: 8
        font.pixelSize: 13
        font.weight: Font.DemiBold
        color: Theme.primary
    }

    // One app: icon, name, what it's playing, live level, mute + slider,
    // and (with more than one output) where its sound goes.
    component AppMixRow: Rectangle {
        id: row
        property var node
        property bool input: false
        property var outputs: []
        readonly property bool muted: node?.audio?.muted ?? false
        readonly property string detail: Audio.appDetail(node)
        implicitHeight: inner.implicitHeight + 20
        radius: Theme.r(18)
        color: Theme.surfaceContainerHigh

        PwNodePeakMonitor { id: peak; node: row.node; enabled: Ui.panel === "cc" && Ui.ccPage === "sound" }

        Column {
            id: inner
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            spacing: 8
            Item {
                width: parent.width
                height: 36
                AppIcon {
                    id: ic
                    size: 32
                    anchors.verticalCenter: parent.verticalCenter
                    entry: ({ icon: Audio.appIcon(row.node), name: Audio.appName(row.node) })
                }
                Column {
                    anchors { left: ic.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter }
                    StyledText {
                        width: parent.width
                        text: Audio.appName(row.node) + (row.input ? " · using the mic" : "")
                        font.pixelSize: 14; font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    StyledText {
                        width: parent.width
                        visible: row.detail !== ""
                        text: row.detail
                        font.pixelSize: 12; font.weight: Font.Normal
                        color: Theme.colOnSurfaceVariant
                        elide: Text.ElideRight
                    }
                }
            }
            M3Slider {
                width: parent.width
                implicitHeight: 40
                iconClickable: true
                muted: row.muted
                accent: row.input ? Theme.tertiary : Theme.secondary
                onAccent: row.input ? Theme.colOnTertiary : Theme.colOnSecondary
                icon: row.input ? (row.muted ? "mic_off" : "mic") : (row.muted ? "volume_off" : "volume_up")
                value: row.node?.audio?.volume ?? 0
                onMoved: v => Audio.setVolume(row.node, v)
                onIconClicked: Audio.toggleMute(row.node)
                // live level of what the app is playing right now
                Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6; leftMargin: 44 }
                    height: 3
                    radius: 1.5
                    color: "transparent"
                    Rectangle {
                        height: parent.height
                        radius: 1.5
                        width: parent.width * Math.min(1, peak.peak) * (row.node?.audio?.volume ?? 0)
                        color: Theme.withAlpha(Theme.colOnSurface, 0.45)
                        visible: !row.muted
                        Behavior on width { NumberAnimation { duration: 80 } }
                    }
                }
            }
            // send this app to another output
            Flow {
                visible: row.outputs.length > 1
                width: parent.width
                spacing: 6
                Repeater {
                    model: row.outputs
                    Chip {
                        required property var modelData
                        size: 30
                        icon: Audio.deviceIcon(modelData, false)
                        text: Audio.deviceName(modelData)
                        onClicked: Audio.moveTo(row.node, modelData)
                    }
                }
            }
        }
    }
}

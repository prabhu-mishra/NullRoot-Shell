import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// Lyrics for the song that's playing, timed to it (from lrclib.net; only the
// artist and title are sent). karaoke: the current line fills as it's sung,
// the next one waits below · list: a scrolling list with the line lit up.
Card {
    id: root
    property string style: "karaoke"
    padding: 18
    readonly property var p: WidgetData.player
    property real pos: 0
    Timer { interval: 200; repeat: true; running: !!root.p && root.p.isPlaying; onTriggered: { root.p.positionChanged(); root.pos = root.p.position } }
    Component.onCompleted: if (!WidgetData.lyrics.length) WidgetData.loadLyrics()
    readonly property bool synced: WidgetData.lyricsState === "synced"
    readonly property int cur: {
        if (!synced) return -1
        const L = WidgetData.lyrics
        let i = -1
        for (let k = 0; k < L.length; k++) { if (L[k].t <= pos + 0.25) i = k; else break }
        return i
    }
    readonly property real lineFill: {
        const L = WidgetData.lyrics
        if (cur < 0 || cur >= L.length) return 0
        const end = cur + 1 < L.length ? L[cur + 1].t : L[cur].t + 4
        return Math.max(0, Math.min(1, (pos - L[cur].t) / Math.max(0.5, end - L[cur].t)))
    }

    Column {
        width: 340
        spacing: 10
        Row {
            spacing: 8
            MaterialIcon { text: "lyrics"; size: 18; color: Theme.primary }
            StyledText { width: 300; text: root.p ? root.p.trackTitle + (root.p.trackArtist ? " · " + root.p.trackArtist : "") : "Nothing playing"; elide: Text.ElideRight; font.pixelSize: 12; color: Theme.colOnSurfaceVariant }
        }
        StyledText {
            visible: !root.synced && WidgetData.lyricsState !== "plain"
            width: parent.width
            text: !root.p ? "Play a song to see its lyrics" : WidgetData.lyricsState === "loading" ? "Finding the lyrics…" : "No timed lyrics for this song"
            font.pixelSize: 16; color: Theme.colOnSurfaceVariant
        }

        // karaoke
        Column {
            visible: root.synced && root.style === "karaoke"
            width: parent.width
            spacing: 8
            Item {
                width: parent.width
                height: now.implicitHeight
                StyledText {
                    id: now
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: WidgetData.lyrics[root.cur]?.text || "♪"
                    font.pixelSize: 24; font.weight: Font.Black
                    color: Theme.withAlpha(Theme.colOnSurface, 0.3)
                }
                // the sung part, painted over by a widening clip
                Item {
                    width: parent.width * root.lineFill
                    height: parent.height
                    clip: true
                    Behavior on width { NumberAnimation { duration: 200 } }
                    StyledText {
                        width: now.width
                        wrapMode: Text.Wrap
                        text: now.text
                        font.pixelSize: 24; font.weight: Font.Black
                        color: Theme.primary
                    }
                }
            }
            StyledText {
                width: parent.width
                wrapMode: Text.Wrap
                text: WidgetData.lyrics[root.cur + 1]?.text ?? ""
                font.pixelSize: 15
                color: Theme.colOnSurfaceVariant
            }
        }

        // list
        ListView {
            id: lv
            visible: (root.synced && root.style === "list") || WidgetData.lyricsState === "plain"
            width: parent.width; height: 200
            clip: true
            interactive: WidgetData.lyricsState === "plain"
            model: WidgetData.lyrics
            spacing: 4
            highlightRangeMode: ListView.ApplyRange
            preferredHighlightBegin: 70; preferredHighlightEnd: 110
            currentIndex: Math.max(0, root.cur)
            highlightMoveDuration: 400
            delegate: StyledText {
                required property var modelData
                required property int index
                width: lv.width
                wrapMode: Text.Wrap
                text: modelData.text || "♪"
                font.pixelSize: index === root.cur ? 18 : 14
                font.weight: index === root.cur ? Font.Bold : Font.Normal
                color: index === root.cur ? Theme.primary : Theme.withAlpha(Theme.colOnSurface, index < root.cur ? 0.35 : 0.65)
                Behavior on font.pixelSize { NumberAnimation { duration: 200 } }
            }
        }
    }
}

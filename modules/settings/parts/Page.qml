import QtQuick
import "../../../config"
import "../../../components"

// Scrolling settings page with a big title.
Flickable {
    id: root
    property string title: ""
    property string sub: ""
    default property alias content: col.data

    // Scroll to a row or group and light it up (Settings' search, Home's tiles).
    // false when the page doesn't have it (yet).
    function reveal(title, group) {
        let row = null, sameTitle = null, grp = null
        const walk = item => {
            for (const c of item.children) {
                if (!c.visible) continue
                if (c.flash && c.title !== undefined) {
                    const named = c.title === title || (c.find ?? "").split("|")[0].trim() === title
                    if (named && c.rows !== undefined) grp = grp ?? c
                    else if (named) {
                        let g = c.parent
                        while (g && g.rows === undefined) g = g.parent
                        if ((g?.title ?? "") === group) row = row ?? c
                        else sameTitle = sameTitle ?? c
                    }
                }
                walk(c)
            }
        }
        walk(col)
        const found = row ?? (group ? sameTitle ?? grp : grp ?? sameTitle)
        if (!found) return false
        for (let g = found; g; g = g.parent) if (g.advanced === true) g.open = true
        seek.item = found; seek.n = 0; seek.restart()
        return true
    }
    // twice: pictures that load above it can push it down
    Timer {
        id: seek
        property var item: null
        property int n: 0
        interval: 280
        onTriggered: {
            if (!item) return
            const y = item.mapToItem(root.contentItem, 0, 0).y
            glide.to = Math.max(0, Math.min(y - 90, root.contentHeight - root.height))
            glide.restart()
            if (n++ === 0) { item.flash(); interval = 700; restart() } else interval = 280
        }
    }
    onMovementStarted: { seek.stop(); glide.stop() }
    NumberAnimation { id: glide; target: root; property: "contentY"; duration: Theme.dur(350); easing.type: Easing.OutCubic }
    contentHeight: col.implicitHeight + 40
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
        id: col
        // readable width, centred when the window is wide; full width when it's narrow
        width: Math.min(root.width - (root.width < 700 ? 40 : 56), 960)
        x: Math.max(root.width < 700 ? 20 : 28, (root.width - width) / 2)
        y: 12
        spacing: 20
        Column {
            width: parent.width
            spacing: 4
            StyledText { text: root.title; font.pixelSize: 26; font.weight: Font.Bold }
            StyledText {
                visible: text !== ""
                width: parent.width
                text: root.sub
                wrapMode: Text.Wrap
                font.pixelSize: 14; font.weight: Font.Normal
                color: Theme.colOnSurfaceVariant
            }
        }
    }

    // scroll bar
    Rectangle {
        visible: root.contentHeight > root.height
        x: root.width - 8
        y: root.contentY + root.visibleArea.yPosition * root.height + 4
        width: 4; radius: 2
        height: Math.max(30, root.visibleArea.heightRatio * root.height - 8)
        color: Theme.outlineVariant
        opacity: root.moving ? 1 : 0.5
    }
}

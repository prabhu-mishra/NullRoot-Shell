pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Owns wallpaper state: the folder listing, the applied wallpaper
// (persisted to ~/.local/state), and whether the switcher dock is open.
Singleton {
    id: root

    readonly property string directory: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    readonly property string fallback: "/usr/share/hypr/wall0.png"
    readonly property bool switcherOpen: Ui.panel === "wallpaper"

    readonly property string current: saved.path !== "" ? saved.path
                                    : model.count > 0 ? model.get(0, "filePath")
                                    : fallback

    readonly property FolderListModel model: FolderListModel {
        folder: "file://" + root.directory
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.bmp",
                      "*.JPG", "*.JPEG", "*.PNG", "*.WEBP",
                      "*.mp4", "*.webm", "*.mkv", "*.mov", "*.MP4", "*.WEBM"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    // ── live wallpapers: videos loop on the desktop; everything that needs a
    //    picture (colours, lock screen, thumbnails) uses one frame of it ──
    readonly property string frames: Quickshell.env("HOME") + "/.cache/nullroot/frames"
    function isVideo(p) { return /\.(mp4|webm|mkv|mov)$/i.test(p ?? "") }
    function stillOf(p) { return isVideo(p) ? frames + "/" + p.replace(/[^A-Za-z0-9._-]/g, "_") + ".jpg" : p }
    readonly property bool live: isVideo(current)
    property int framesTick: 0                 // bumps when new frames are made
    readonly property string still: { framesTick; return stillOf(current) }
    function makeFrames() {
        const vids = []
        for (let i = 0; i < model.count; i++) { const f = model.get(i, "filePath"); if (isVideo(f)) vids.push(f) }
        if (isVideo(saved.path) && !vids.includes(saved.path)) vids.push(saved.path)
        if (!vids.length) return
        if (frameMaker.running) { frameTimer.restart(); return }
        frameMaker.command = ["sh", "-c", 'mkdir -p "$1"; d="$1"; shift; for v; do o="$d/$(printf %s "$v" | sed "s/[^A-Za-z0-9._-]/_/g").jpg"; '
            + '[ -s "$o" ] || ffmpeg -loglevel error -y -ss 1 -i "$v" -frames:v 1 -q:v 3 "$o" </dev/null || ffmpeg -loglevel error -y -i "$v" -frames:v 1 "$o" </dev/null; done',
            "sh", frames].concat(vids)
        frameMaker.running = true
    }
    Process { id: frameMaker; onExited: root.framesTick++ }
    Connections { target: root.model; function onCountChanged() { frameTimer.restart() } }
    Timer { id: frameTimer; interval: 600; onTriggered: root.makeFrames() }
    Component.onCompleted: frameTimer.restart()

    function set(path) {
        if (!path || path === saved.path) return
        saved.path = path
        stateFile.writeAdapter()
        if (isVideo(path)) makeFrames()
    }

    function random() {
        if (model.count < 2) return
        let i
        do { i = Math.floor(Math.random() * model.count) }
        while (model.get(i, "filePath") === current)
        set(model.get(i, "filePath"))
    }

    function indexOfCurrent() {
        for (let i = 0; i < model.count; i++)
            if (model.get(i, "filePath") === current) return i
        return 0
    }

    FileView {
        id: stateFile
        path: Quickshell.statePath("wallpaper.json")
        blockLoading: true
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }
        adapter: JsonAdapter {
            id: saved
            property string path: ""
        }
    }
}

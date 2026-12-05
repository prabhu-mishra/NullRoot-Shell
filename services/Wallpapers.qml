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
                      "*.JPG", "*.JPEG", "*.PNG", "*.WEBP"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    function set(path) {
        if (!path || path === saved.path) return
        saved.path = path
        stateFile.writeAdapter()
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

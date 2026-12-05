import QtQuick
import Quickshell

// Launcher part: type the trigger from plugin.json ("!" by default) in the
// launcher, then some text. items() gives the rows, run() is called on Enter.
// Each item: { name, comment?, icon? (Material Symbols name) } plus anything you like.
Scope {
    property var plugin                       // given by NullRoot

    function items(text) {
        if (!text) return [{ name: "Type something after the trigger", comment: "e.g. !hello", icon: "keyboard" }]
        return [
            { name: "Copy “" + text + "”", comment: "to the clipboard", icon: "content_copy", action: "copy", text: text },
            { name: "Search the web for “" + text + "”", icon: "travel_explore", action: "web", text: text }
        ]
    }

    function run(item) {
        if (item.action === "copy") Quickshell.execDetached(["wl-copy", item.text])
        else if (item.action === "web") Qt.openUrlExternally("https://duckduckgo.com/?q=" + encodeURIComponent(item.text))
    }
}

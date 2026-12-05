pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Hyprland 0.5x uses a Lua config: dispatchers take Lua expressions,
// so the legacy "workspace 3" strings no longer work. Wrap them here.
Singleton {
    function focusWorkspace(target) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "${target}" })`)
    }
    function exit() {
        Hyprland.dispatch("hl.dsp.exit()")
    }
}

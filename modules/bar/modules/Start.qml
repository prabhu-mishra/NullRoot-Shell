import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// Start button: the NullRoot logo; opens the launcher.
Island {
    interactive: true
    padding: 6
    onClicked: Ui.toggle("launcher")
    // the NullRoot logo: wiggles when you point at it, builds itself again when the launcher opens
    NullLogo {
        id: logo
        size: 26
        tile: true
        blink: Ui.panel === "launcher"
        hovered: hover.hovered || Ui.panel === "launcher"
        HoverHandler { id: hover }
        Connections { target: Ui; function onPanelChanged() { if (Ui.panel === "launcher") logo.play() } }
    }
}

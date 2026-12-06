import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// Momo's running timer / focus session in the bar. Click: her timer tab.
Island {
    visible: MomoTimer.mode !== ""
    interactive: true
    padding: 8
    spacing: 6
    onClicked: Momo.openPanel("timer")
    MaterialIcon {
        text: MomoTimer.mode === "focus" ? (MomoTimer.phase === "focus" ? "psychiatry" : "coffee") : MomoTimer.mode === "stopwatch" ? "timer" : "hourglass_top"
        size: 16; fill: 1
        color: MomoTimer.paused ? Theme.colOnSurfaceVariant : MomoTimer.phase === "short" || MomoTimer.phase === "long" ? Theme.tertiary : Theme.primary
    }
    StyledText { visible: !Theme.barVertical; text: MomoTimer.text; font.pixelSize: 12; font.features: { "tnum": 1 }; opacity: MomoTimer.paused ? 0.6 : 1 }
}

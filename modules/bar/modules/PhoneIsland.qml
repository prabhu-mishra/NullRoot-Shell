import QtQuick
import "../../../config"
import "../../../components"
import "../../../services"

// Connected phone/tablet battery (KDE Connect). Click: the Phones page.
Island {
    id: chip
    readonly property var d: Phones.main
    visible: Config.o.barPhone && d !== null
    interactive: true
    padding: 8
    spacing: 4
    onClicked: { Ui.ccPage = "phones"; Ui.open("cc") }
    MaterialIcon {
        text: Phones.icon(chip.d)
        size: 16; fill: 1
        color: chip.d && chip.d.battery >= 0 && chip.d.battery <= 15 && !chip.d.charging ? Theme.errorColor : Theme.primary
    }
    StyledText {
        visible: !Theme.barVertical && chip.d !== null && chip.d.battery >= 0
        text: chip.d ? chip.d.battery + "%" + (chip.d.charging ? "⚡" : "") : ""
        font.pixelSize: 12; font.features: { "tnum": 1 }
    }
}

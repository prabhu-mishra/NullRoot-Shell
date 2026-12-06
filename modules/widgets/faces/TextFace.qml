import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import "../../../config"
import "../../../components"
import "../../../services"

// Your own words on the desktop: a quote, a name, a reminder.
// plain: bare text with a soft shadow · outline: outlined letters · card: on a card.
// Edit widgets to type it; ⚙ for font, colour and alignment; −/+ for size.
Item {
    id: root
    property string style: "plain"
    property var widget: ({})
    readonly property string words: widget.text || "Double-click to write"
    readonly property string fam: ({ display: Theme.fontFamily, sans: "Roboto", serif: "Noto Serif", mono: "monospace", hand: "Caveat, Comic Sans MS, cursive" })[widget.font ?? "display"] ?? Theme.fontFamily
    readonly property color tint: ({ primary: Theme.primary, tertiary: Theme.tertiary, white: "white", surface: Theme.colOnSurface })[widget.tint ?? "primary"] ?? Theme.primary
    readonly property int align: ({ left: Text.AlignLeft, center: Text.AlignHCenter, right: Text.AlignRight })[widget.align ?? "left"] ?? Text.AlignLeft
    property bool editing: false
    implicitWidth: Math.min(520, Math.max(120, shown.implicitWidth)) + (style === "card" ? 40 : 8)
    implicitHeight: (editing ? editor.implicitHeight : shown.implicitHeight) + (style === "card" ? 36 : 8)

    Rectangle {
        visible: root.style === "card"
        anchors.fill: parent
        radius: Theme.radiusXL
        color: Theme.withAlpha(Theme.surfaceContainer, Theme.panelOpacity * 0.92)
        border.width: 1
        border.color: Theme.withAlpha(Theme.outlineVariant, 0.45)
    }
    Text {
        id: shown
        visible: !root.editing
        anchors.centerIn: parent
        width: Math.min(520, implicitWidth)
        text: root.words
        wrapMode: Text.Wrap
        horizontalAlignment: root.align
        font.family: root.fam
        font.pixelSize: 34
        font.weight: Font.Bold
        color: root.style === "outline" ? "transparent" : root.tint
        style: root.style === "outline" ? Text.Outline : Text.Normal
        styleColor: root.tint
        opacity: root.widget.text ? 1 : 0.5
        layer.enabled: root.style === "plain"
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Theme.withAlpha("black", 0.5); shadowBlur: 0.5; shadowVerticalOffset: 2 }
    }
    TextArea {
        id: editor
        visible: root.editing
        anchors.centerIn: parent
        width: Math.max(260, shown.width)
        text: root.widget.text ?? ""
        wrapMode: Text.Wrap
        horizontalAlignment: root.align
        font.family: root.fam
        font.pixelSize: 34
        font.weight: Font.Bold
        color: root.tint
        placeholderText: "Write something…"
        background: Rectangle { radius: Theme.r(12); color: Theme.withAlpha(Theme.surfaceContainerHighest, 0.8); border.width: 2; border.color: Theme.primary }
        Keys.onEscapePressed: root.finish()
        Keys.onReturnPressed: e => { if (e.modifiers & Qt.ShiftModifier) e.accepted = false; else root.finish() }
        onActiveFocusChanged: if (!activeFocus && root.editing) root.finish()
    }
    function finish() { Widgets.update(widget.id, { text: editor.text.trim() }); editing = false }
    MouseArea {
        anchors.fill: parent
        enabled: !root.editing && !Ui.widgetEdit
        onDoubleClicked: { root.editing = true; editor.forceActiveFocus(); editor.cursorPosition = editor.length }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Material 3 design tokens. Colours come from the wallpaper
// (scripts/theme.py -> colors.json); the values in the adapter below are the
// M3 baseline fallback used until the first palette is generated.
Singleton {
    id: root

    // ── Colour roles (animate when the wallpaper changes) ───────
    property color primary:                 pal.primary
    property color colOnPrimary:            pal.colOnPrimary
    property color primaryContainer:        pal.primaryContainer
    property color colOnPrimaryContainer:   pal.colOnPrimaryContainer
    property color secondary:               pal.secondary
    property color colOnSecondary:          pal.colOnSecondary
    property color secondaryContainer:      pal.secondaryContainer
    property color colOnSecondaryContainer: pal.colOnSecondaryContainer
    property color tertiary:                pal.tertiary
    property color colOnTertiary:           pal.colOnTertiary
    property color tertiaryContainer:       pal.tertiaryContainer
    property color colOnTertiaryContainer:  pal.colOnTertiaryContainer
    property color errorColor:              pal.errorColor
    property color colOnError:              pal.colOnError
    property color errorContainer:          pal.errorContainer
    property color colOnErrorContainer:     pal.colOnErrorContainer
    property color surface:                 pal.surface
    // Hyprland shows this colour at login until the shell (and its wallpaper) is up,
    // instead of its own logo wallpaper: system/hyprland/nullroot.lua reads the file
    onSurfaceChanged: hyprBg.restart()
    property Timer hyprBg: Timer {
        interval: 1500; running: true
        onTriggered: Quickshell.execDetached(["sh", "-c", 'mkdir -p "$HOME/.cache/nullroot" && echo "$1" > "$HOME/.cache/nullroot/background"',
                                              "sh", "rgb(" + root.surface.toString().replace("#", "").slice(-6) + ")"])
    }
    property color surfaceDim:              pal.surfaceDim
    property color surfaceBright:           pal.surfaceBright
    property color surfaceContainerLowest:  pal.surfaceContainerLowest
    property color surfaceContainerLow:     pal.surfaceContainerLow
    property color surfaceContainer:        pal.surfaceContainer
    property color surfaceContainerHigh:    pal.surfaceContainerHigh
    property color surfaceContainerHighest: pal.surfaceContainerHighest
    property color colOnSurface:            pal.colOnSurface
    property color colOnSurfaceVariant:     pal.colOnSurfaceVariant
    property color outline:                 pal.outline
    property color outlineVariant:          pal.outlineVariant
    property color inverseSurface:          pal.inverseSurface
    property color colInverseOnSurface:     pal.colInverseOnSurface
    property color inversePrimary:          pal.inversePrimary

    readonly property int colorDur: 700
    Behavior on primary { ColorAnimation { duration: root.colorDur } }
    Behavior on colOnPrimary { ColorAnimation { duration: root.colorDur } }
    Behavior on primaryContainer { ColorAnimation { duration: root.colorDur } }
    Behavior on colOnPrimaryContainer { ColorAnimation { duration: root.colorDur } }
    Behavior on secondary { ColorAnimation { duration: root.colorDur } }
    Behavior on colOnSecondary { ColorAnimation { duration: root.colorDur } }
    Behavior on secondaryContainer { ColorAnimation { duration: root.colorDur } }
    Behavior on colOnSecondaryContainer { ColorAnimation { duration: root.colorDur } }
    Behavior on tertiary { ColorAnimation { duration: root.colorDur } }
    Behavior on colOnTertiary { ColorAnimation { duration: root.colorDur } }
    Behavior on tertiaryContainer { ColorAnimation { duration: root.colorDur } }
    Behavior on colOnTertiaryContainer { ColorAnimation { duration: root.colorDur } }
    Behavior on errorColor { ColorAnimation { duration: root.colorDur } }
    Behavior on colOnError { ColorAnimation { duration: root.colorDur } }
    Behavior on errorContainer { ColorAnimation { duration: root.colorDur } }
    Behavior on colOnErrorContainer { ColorAnimation { duration: root.colorDur } }
    Behavior on surface { ColorAnimation { duration: root.colorDur } }
    Behavior on surfaceDim { ColorAnimation { duration: root.colorDur } }
    Behavior on surfaceBright { ColorAnimation { duration: root.colorDur } }
    Behavior on surfaceContainerLowest { ColorAnimation { duration: root.colorDur } }
    Behavior on surfaceContainerLow { ColorAnimation { duration: root.colorDur } }
    Behavior on surfaceContainer { ColorAnimation { duration: root.colorDur } }
    Behavior on surfaceContainerHigh { ColorAnimation { duration: root.colorDur } }
    Behavior on surfaceContainerHighest { ColorAnimation { duration: root.colorDur } }
    Behavior on colOnSurface { ColorAnimation { duration: root.colorDur } }
    Behavior on colOnSurfaceVariant { ColorAnimation { duration: root.colorDur } }
    Behavior on outline { ColorAnimation { duration: root.colorDur } }
    Behavior on outlineVariant { ColorAnimation { duration: root.colorDur } }
    Behavior on inverseSurface { ColorAnimation { duration: root.colorDur } }
    Behavior on colInverseOnSurface { ColorAnimation { duration: root.colorDur } }
    Behavior on inversePrimary { ColorAnimation { duration: root.colorDur } }

    function reloadColors() { colorFile.reload() }

    FileView {
        id: colorFile
        path: Quickshell.statePath("colors.json")
        blockLoading: true
        printErrors: false
        adapter: JsonAdapter {
            id: pal
            property string primary:                 "#D0BCFF"
            property string colOnPrimary:            "#381E72"
            property string primaryContainer:        "#4F378B"
            property string colOnPrimaryContainer:   "#EADDFF"
            property string secondary:               "#CCC2DC"
            property string colOnSecondary:          "#332D41"
            property string secondaryContainer:      "#4A4458"
            property string colOnSecondaryContainer: "#E8DEF8"
            property string tertiary:                "#EFB8C8"
            property string colOnTertiary:           "#492532"
            property string tertiaryContainer:       "#633B48"
            property string colOnTertiaryContainer:  "#FFD8E4"
            property string errorColor:              "#F2B8B5"
            property string colOnError:              "#601410"
            property string errorContainer:          "#8C1D18"
            property string colOnErrorContainer:     "#F9DEDC"
            property string surface:                 "#141218"
            property string surfaceDim:              "#141218"
            property string surfaceBright:           "#3B383E"
            property string surfaceContainerLowest:  "#0F0D13"
            property string surfaceContainerLow:     "#1D1B20"
            property string surfaceContainer:        "#211F26"
            property string surfaceContainerHigh:    "#2B2930"
            property string surfaceContainerHighest: "#36343B"
            property string colOnSurface:            "#E6E0E9"
            property string colOnSurfaceVariant:     "#CAC4D0"
            property string outline:                 "#938F99"
            property string outlineVariant:          "#49454F"
            property string inverseSurface:          "#E6E0E9"
            property string colInverseOnSurface:     "#322F35"
            property string inversePrimary:          "#6750A4"
        }
    }

    // ── Shape (M3 corner scale, × Settings → Theme & colours → Corner rounding) ──
    readonly property real rounding: Config.o.rounding
    readonly property int radiusSmall: Math.round(8 * rounding)
    readonly property int radiusMedium: Math.round(12 * rounding)
    readonly property int radiusLarge: Math.round(16 * rounding)
    readonly property int radiusXL: Math.round(28 * rounding)
    readonly property int radiusFull: 999
    function r(px) { return Math.round(px * rounding) }   // scale any other radius

    // ── Type ────────────────────────────────────────────────────
    readonly property string fontFamily: Config.o.fontFamily
    readonly property string iconFamily: "Material Symbols Rounded"
    readonly property int fontLabel: 13
    readonly property int fontBody: 14
    readonly property int iconSize: 20

    // ── Bar layout ──────────────────────────────────────────────
    readonly property int barHeight: 40       // whole bar (islands sit inside it)
    readonly property int barMargin: 6
    readonly property int islandHeight: 32
    readonly property int pillHeight: 32
    // bar corner rounding (Settings → Bar): 0 square … 1 full pill
    readonly property real barRound: Math.max(0, Math.min(1, Config.o.barRadius / 16))
    function barR(px) { return px * barRound }
    readonly property int screenCorner: Math.round(18 * barRound)    // strip style: curve into the screen corners
    // which screen edge the bar sits on: top | bottom | left | right
    // notch / island: no bar, just the notch at the top (modules/island/Notch.qml)
    readonly property bool barless: Config.o.barStyle === "notch" || Config.o.barStyle === "island"
    readonly property string barPosition: barless ? "top" : ["top", "bottom", "left", "right"].includes(Config.o.barPosition) ? Config.o.barPosition : "top"
    readonly property bool barVertical: barPosition === "left" || barPosition === "right"
    // room a panel leaves on a screen edge so it doesn't cover the bar
    function edgeInset(edge) { return edge === barPosition ? barHeight + 6 : 12 }
    readonly property int spacing: 6
    readonly property int workspaceCount: Config.o.workspaceCount
    readonly property real panelOpacity: Config.o.panelOpacity

    // ── Motion (M3 Expressive: springy open, quick close) ───────
    // Config.o.motion: 0 = off, 0.6 fast, 1 normal, 1.5 relaxed
    readonly property real motion: Config.o.motion
    readonly property bool animate: motion > 0.01
    function dur(ms) { return Math.max(1, Math.round(ms * motion)) }
    readonly property int durShort: dur(150)
    readonly property int durMedium: dur(300)
    readonly property int springIn: dur(520)
    readonly property int springOut: dur(200)
    readonly property real springOvershoot: 1.35

    // M3 state layer opacities
    readonly property real hoverOpacity: 0.08
    readonly property real pressOpacity: 0.12

    function withAlpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
}

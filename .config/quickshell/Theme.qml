pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 13
    readonly property int smallFontSize: 11
    readonly property int iconFontSize: 14

    // One Dark / Waybar semantic accent colours
    readonly property color accentBlue: "#61afef"
    readonly property color accentRed: "#e06c75"
    readonly property color accentGreen: "#98c379"
    readonly property color accentYellow: "#e5c07b"
    readonly property color accentOrange: "#d19a66"
    readonly property color accentPurple: "#c678dd"
    readonly property color muted: "#777777"

    // Material 3 tokens populated live from Matugen's colors.json
    property color surface: "#191114"
    property color surfaceContainer: "#251d21"
    property color surfaceContainerHigh: "#30282b"
    property color surfaceContainerHighest: "#3b3236"
    property color textPrimary: "#eedfe3"
    property color textSecondary: "#d4c2c8"
    property color primary: "#fdb0d3"
    property color textOnPrimary: "#521d3a"
    property color secondary: "#e0bdcb"
    property color tertiary: "#f2bb99"
    property color outline: "#9d8d92"
    property color outlineVariant: "#504348"
    property color error: "#ffb4ab"
    property color errorContainer: "#93000a"
    property color textOnError: "#ffdad6"

    // Derived frosted surfaces matching Hyprland blur rules
    readonly property color barBackground: Qt.rgba(surface.r, surface.g, surface.b, 0.85)
    readonly property color panelBackground: Qt.rgba(surfaceContainer.r, surfaceContainer.g, surfaceContainer.b, 0.90)
    readonly property color cardBackground: Qt.rgba(surfaceContainerHigh.r, surfaceContainerHigh.g, surfaceContainerHigh.b, 0.88)
    readonly property color hoverBackground: Qt.rgba(surfaceContainerHighest.r, surfaceContainerHighest.g, surfaceContainerHighest.b, 0.92)
    readonly property color borderSubtle: Qt.rgba(outlineVariant.r, outlineVariant.g, outlineVariant.b, 0.65)
    readonly property color urgentRedBg: Qt.rgba(errorContainer.r, errorContainer.g, errorContainer.b, 0.45)

    readonly property int barHeight: 36
    readonly property int barMargin: 6
    readonly property int popupGap: 6
    readonly property int radiusPill: 10
    readonly property int radiusCard: 14
    readonly property int radiusSmall: 8

    function applyJson(raw) {
        if (!raw || raw.trim().length === 0)
            return
        try {
            const c = JSON.parse(raw)
            if (c.surface) surface = c.surface
            if (c.surface_container) surfaceContainer = c.surface_container
            if (c.surface_container_high) surfaceContainerHigh = c.surface_container_high
            if (c.surface_container_highest) surfaceContainerHighest = c.surface_container_highest
            if (c.on_surface) textPrimary = c.on_surface
            if (c.on_surface_variant) textSecondary = c.on_surface_variant
            if (c.primary) primary = c.primary
            if (c.on_primary) textOnPrimary = c.on_primary
            if (c.secondary) secondary = c.secondary
            if (c.tertiary) tertiary = c.tertiary
            if (c.outline) outline = c.outline
            if (c.outline_variant) outlineVariant = c.outline_variant
            if (c.error) error = c.error
            if (c.error_container) errorContainer = c.error_container
            if (c.on_error_container) textOnError = c.on_error_container
        } catch (e) {
            console.warn("Theme: failed to parse colors.json:", e)
        }
    }

    property FileView _colorsWatcher: FileView {
        path: Quickshell.shellPath("colors.json")
        watchChanges: true
        onLoaded: root.applyJson(text())
        onFileChanged: reload()
    }
}

import QtQuick
import Quickshell.Io
import qs.Common

Item {
    id: tokens
    visible: false

    property string accentSource: "primary"      // "primary" | "secondary" | "tertiary" | "custom"
    property color customAccent: "#A855F7"
    property real skewAngle: -8
    property bool blurEnabled: true
    property real scrimOpacity: 0.58
    property real uiScale: 1.0
    property real cardOpacity: 0.86
    property real knobStrokeWidth: 8

    property string iconColorMode: "dms"         // "dms" | "colored" | "custom"
    property string iconStyle: "filled"          // "filled" | "outline"
    property color iconCustomColor: "#FFFFFF"
    property bool iconShowBackdrop: true

    readonly property color accentColor: {
        switch (accentSource) {
        case "secondary":
            return Theme.secondary
        case "tertiary":
            return Theme.tertiary ?? Theme.primary
        case "custom":
            return customAccent
        default:
            return Theme.primary
        }
    }

    readonly property bool iconTintEnabled: iconColorMode !== "colored"
    readonly property color iconTintColor: {
        if (iconColorMode === "custom")
            return iconCustomColor
        if (iconColorMode === "dms")
            return accentColor
        return "#14161D"
    }

    // Existing components keep their role names; the colors now come from the
    // host Material 3 roles so the plugin follows the dynamic theme.
    function actionColor(action) {
        switch (action) {
        case "I.Accept":
        case "I.Guide":
        case "I.Start":
        case "I.Select":
            return m3Primary
        case "I.Refuse":
            return Theme.error ?? m3Primary
        case "I.Action":
            return Theme.secondary ?? m3Primary
        case "I.Options":
            return Theme.tertiary ?? m3Primary
        default:
            return m3OnSurface
        }
    }

    function surfaceColor(role, opacityMultiplier) {
        const alpha = role === "card"
            ? Math.max(0.55, Math.min(1.0, cardOpacity * (opacityMultiplier ?? 1.0)))
            : 1.0
        return m3Alpha(role === "chrome" ? m3SurfaceContainer : m3SurfaceHigh, alpha)
    }

    function disabledSurfaceColor(role) {
        return m3Alpha(m3SurfaceContainer, 0.7)
    }

    function onSurfaceColor(role) {
        return m3OnSurface
    }

    function disabledOnSurfaceColor(role) {
        return m3OnSurfaceVariant
    }

    readonly property color errorColor: Theme.error ?? "#B00020"

    // Material 3 roles. The plugin runs inside DMS, so the tonal surfaces come
    // from the host theme (Matugen) instead of a second palette.
    readonly property color m3Surface: Theme.surface ?? Theme.surfaceContainer
    readonly property color m3SurfaceLow: Theme.surfaceContainerLow ?? Theme.surfaceContainer
    readonly property color m3SurfaceContainer: Theme.surfaceContainer
    readonly property color m3SurfaceHigh: Theme.surfaceContainerHigh ?? Theme.surfaceContainer
    readonly property color m3SurfaceHighest: Theme.surfaceContainerHighest ?? Theme.surfaceContainerHigh
    readonly property color m3OnSurface: Theme.onSurface ?? Theme.surfaceText
    readonly property color m3OnSurfaceVariant: Theme.onSurfaceVariant ?? Theme.surfaceVariantText
    readonly property color m3OutlineVariant: Theme.outlineVariant ?? Theme.outline
    readonly property color m3Primary: Theme.primary
    readonly property color m3OnPrimary: Theme.onPrimary ?? Theme.surfaceText
    readonly property color m3SecondaryContainer: Theme.secondaryContainer ?? Theme.primaryContainer
    readonly property color m3OnSecondaryContainer: Theme.onSecondaryContainer ?? Theme.onPrimaryContainer

    function m3Alpha(color, alpha) {
        return Qt.rgba(color.r, color.g, color.b, Math.max(0, Math.min(1, alpha ?? 1)))
    }

    function borderColor(role) {
        return m3Alpha(m3OutlineVariant, 0.6)
    }

    function scrimColor(alphaMultiplier) {
        const mult = alphaMultiplier ?? 1.0
        const alpha = Math.max(0, Math.min(0.92, scrimOpacity * mult))
        // Scrim global siempre oscuro
        return Qt.rgba(0.04, 0.05, 0.08, alpha)
    }

    FileView {
        id: uiConfigFile
        path: Qt.resolvedUrl("../../uiconfig.json").toString().replace("file://", "")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const cfg = JSON.parse(text())
                if (cfg?.theme) {
                    if (typeof cfg.theme.cardOpacity === "number")
                        tokens.cardOpacity = Math.max(0.55, Math.min(1.0, cfg.theme.cardOpacity))
                    if (typeof cfg.theme.accentSource === "string")
                        tokens.accentSource = cfg.theme.accentSource
                    if (typeof cfg.theme.customAccent === "string")
                        tokens.customAccent = cfg.theme.customAccent
                    if (typeof cfg.theme.skewAngle === "number")
                        tokens.skewAngle = cfg.theme.skewAngle
                    if (typeof cfg.theme.blurEnabled === "boolean")
                        tokens.blurEnabled = cfg.theme.blurEnabled
                    if (typeof cfg.theme.scrimOpacity === "number")
                        tokens.scrimOpacity = cfg.theme.scrimOpacity
                    if (typeof cfg.theme.scale === "number")
                        tokens.uiScale = cfg.theme.scale
                    if (typeof cfg.theme.knobStrokeWidth === "number")
                        tokens.knobStrokeWidth = Math.max(1, cfg.theme.knobStrokeWidth)
                }
                if (cfg?.icons) {
                    if (typeof cfg.icons.colorMode === "string") {
                        // Migración explícita: el valor previo "native" equivale a "colored"
                        tokens.iconColorMode = cfg.icons.colorMode === "native"
                            ? "colored"
                            : cfg.icons.colorMode
                    }
                    if (typeof cfg.icons.style === "string")
                        tokens.iconStyle = cfg.icons.style
                    if (typeof cfg.icons.customColor === "string")
                        tokens.iconCustomColor = cfg.icons.customColor
                    if (typeof cfg.icons.showBackdrop === "boolean")
                        tokens.iconShowBackdrop = cfg.icons.showBackdrop
                }
            } catch (e) {
                console.warn("DuxConsole [StyleTokens]: Error en uiconfig.json ->", e)
            }
        }
    }
}

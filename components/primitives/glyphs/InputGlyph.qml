import QtQuick
import QtQuick.Effects
import qs.Common
import qs.Widgets

StyledRect {
    id: glyphRoot

    property var iconsPadManager: null
    property var styleTokens: null
    property string action: ""
    property bool badge: false
    property real badgeSize: 32
    property real iconSize: 24
    property real keyHeight: 28

    readonly property var resolved: {
        // Dependencia reactiva explícita de dispositivo, configs y estilo de iconos
        const _dev = iconsPadManager?.inputManager?.activeDevice ?? ""
        const _inCfg = iconsPadManager?.inputManager?.config ?? null
        const _icCfg = iconsPadManager?.iconsConfig ?? null
        const _cm = styleTokens?.iconColorMode ?? ""
        const _st = styleTokens?.iconStyle ?? ""
        const _bd = styleTokens?.iconShowBackdrop ?? true
        void(_dev)
        void(_inCfg)
        void(_icCfg)
        void(_cm)
        void(_st)
        void(_bd)
        return (iconsPadManager && action)
            ? iconsPadManager.resolve(action)
            : ({
                type: "key",
                label: action,
                source: "",
                isMonochrome: true,
                colorMode: "dms",
                showBackdrop: true
            })
    }

    readonly property bool useSvg: resolved.type === "svg"
        && resolved.source !== ""
        && svgIcon.status !== Image.Error

    readonly property bool showBadge: badge || Boolean(resolved.showBackdrop)
    readonly property bool tintActive: useSvg && Boolean(resolved.isMonochrome)

    readonly property color tintColor: {
        if (resolved.colorMode === "custom")
            return styleTokens?.iconCustomColor ?? "#FFFFFF"
        if (resolved.colorMode === "dms")
            return styleTokens && typeof styleTokens.actionColor === "function"
                ? styleTokens.actionColor(action)
                : (styleTokens ? styleTokens.accentColor : Theme.primary)
        return "#14161D"
    }
    readonly property color badgeColor: styleTokens
        ? (styleTokens.m3SurfaceHighest ?? Theme.surfaceContainerHighest)
        : (Theme.surfaceContainerHighest ?? Theme.surfaceContainerHigh ?? "#FFFFFF")
    readonly property color badgeBorderColor: styleTokens
        ? styleTokens.m3OutlineVariant
        : (Theme.outlineVariant ?? Theme.outline ?? "#303030")
    readonly property color keyTextColor: styleTokens
        ? styleTokens.m3OnSurface
        : (Theme.onSurface ?? "#F2F4F8")
    readonly property bool coloredBadge: useSvg && showBadge && resolved.colorMode === "colored"

    implicitWidth: useSvg
        ? (showBadge ? badgeSize : iconSize)
        : Math.max(30, keyLabel.implicitWidth + Theme.spacingS * 2)
    implicitHeight: useSvg ? (showBadge ? badgeSize : iconSize) : keyHeight
    radius: useSvg ? (showBadge ? height / 2 : 0) : 6
    color: useSvg
        ? (showBadge ? (coloredBadge ? "#FFFFFF" : badgeColor) : "transparent")
        : badgeColor
    border.width: useSvg ? (showBadge ? 1 : 0) : 1
    border.color: badgeBorderColor

    Image {
        id: svgIcon
        anchors.centerIn: parent
        width: glyphRoot.iconSize
        height: glyphRoot.iconSize
        sourceSize.width: glyphRoot.iconSize
        sourceSize.height: glyphRoot.iconSize
        visible: glyphRoot.useSvg && !glyphRoot.tintActive
        source: glyphRoot.resolved.type === "svg" ? glyphRoot.resolved.source : ""
        fillMode: Image.PreserveAspectFit
        smooth: true
    }

    MultiEffect {
        anchors.fill: svgIcon
        source: svgIcon
        visible: glyphRoot.tintActive
        colorization: 1.0
        colorizationColor: glyphRoot.tintColor
    }

    StyledText {
        id: keyLabel
        anchors.centerIn: parent
        visible: !glyphRoot.useSvg
        text: glyphRoot.resolved.label
        font.pixelSize: Theme.fontSizeSmall + 1
        font.weight: Font.DemiBold
        color: glyphRoot.keyTextColor
    }
}

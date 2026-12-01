import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon

// Compact semantic label. Informational only: it is never a focus target.
Rectangle {
    id: chip

    property string text: ""
    property string iconName: ""
    property string role: "neutral"    // "neutral" | "accent" | "primary" | "error"
    property bool compact: false
    property var styleTokens: null

    readonly property real contentHeight: compact ? 28 : 32
    readonly property color containerColor: {
        if (!styleTokens)
            return Theme.surfaceContainerHigh
        if (role === "accent")
            return styleTokens.m3SecondaryContainer
        if (role === "primary")
            return styleTokens.m3Primary
        if (role === "error")
            return styleTokens.m3Alpha(styleTokens.errorColor, 0.16)
        return styleTokens.m3SurfaceHighest
    }
    readonly property color contentColor: {
        if (!styleTokens)
            return Theme.onSurface
        if (role === "accent")
            return styleTokens.m3OnSecondaryContainer
        if (role === "primary")
            return styleTokens.m3OnPrimary
        if (role === "error")
            return styleTokens.errorColor
        return styleTokens.m3OnSurface
    }

    implicitHeight: contentHeight
    implicitWidth: content.implicitWidth + Theme.spacingL * 2
    radius: height / 2
    color: containerColor
    border.width: role === "neutral" ? 1 : 0
    border.color: styleTokens ? styleTokens.m3Alpha(styleTokens.m3OutlineVariant, 0.6) : Theme.outlineVariant
    Accessible.role: Accessible.StaticText
    Accessible.name: text

    Row {
        id: content
        anchors.centerIn: parent
        spacing: Theme.spacingXS

        DCommon.DIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.iconName !== ""
            name: chip.iconName
            size: chip.compact ? 14 : 16
            color: chip.contentColor
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.text !== ""
            text: chip.text
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            color: chip.contentColor
        }
    }
}

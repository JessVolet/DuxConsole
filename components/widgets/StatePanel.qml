import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../primitives/buttons"
import "../primitives/feedback"

// Uniform loading/empty/error/stale surface. The owner decides how to react to
// the action; this component never fetches or retries anything by itself.
Rectangle {
    id: panel

    property string status: "empty"     // "loading" | "empty" | "error" | "stale"
    property string title: ""
    property string message: ""
    property string actionLabel: ""
    property string iconName: ""
    property bool compact: false
    property bool focused: false
    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null

    signal actionTriggered()

    readonly property string resolvedIcon: {
        if (iconName !== "")
            return iconName
        if (!iconsPadManager)
            return ""
        return iconsPadManager.resolveUiName(state)
    }
    readonly property color accent: state === "error"
        ? (styleTokens ? styleTokens.errorColor : Theme.error)
        : (styleTokens ? styleTokens.m3OnSurface : Theme.onSurface)
    readonly property color muted: styleTokens ? styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant

    implicitHeight: compact ? 56 : Math.max(220, contentColumn.implicitHeight + Theme.spacingXL * 2)
    radius: Theme.cornerRadius
    color: styleTokens ? styleTokens.m3SurfaceLow : Theme.surfaceContainerLow
    border.width: 1
    border.color: styleTokens ? styleTokens.m3Alpha(styleTokens.m3OutlineVariant, 0.6) : Theme.outlineVariant
    Accessible.role: state === "error" ? Accessible.AlertMessage : Accessible.StaticText
    Accessible.name: [panel.title, panel.message].filter(part => part !== "").join(". ")

    Item {
        anchors.fill: parent
        anchors.margins: Theme.spacingL
        visible: panel.compact

        DCommon.DIcon {
            id: compactIcon
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: panel.resolvedIcon !== "" && panel.status !== "loading"
            name: panel.resolvedIcon
            size: 20
            color: panel.accent
        }

        SkeletonBlock {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: panel.status === "loading"
            width: 20
            height: 20
            circle: true
            styleTokens: panel.styleTokens
            motionTokens: panel.motionTokens
        }

        StyledText {
            anchors.left: parent.left
            anchors.leftMargin: 20 + Theme.spacingS
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: panel.message !== "" ? panel.message : panel.title
            font.pixelSize: Theme.fontSizeMedium
            color: panel.muted
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }

    Column {
        id: contentColumn
        anchors.centerIn: parent
        width: Math.max(0, parent.width - Theme.spacingXL * 2)
        spacing: Theme.spacingM
        visible: !panel.compact

        SkeletonBlock {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: panel.status === "loading"
            width: 48
            height: 48
            circle: true
            styleTokens: panel.styleTokens
            motionTokens: panel.motionTokens
        }

        DCommon.DIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: panel.resolvedIcon !== "" && panel.status !== "loading"
            name: panel.resolvedIcon
            size: 48
            color: panel.accent
        }

        StyledText {
            width: parent.width
            text: panel.title
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 2
            font.pixelSize: Theme.fontSizeXLarge
            font.weight: Font.Bold
            color: panel.accent
        }

        StyledText {
            width: parent.width
            visible: panel.message !== ""
            text: panel.message
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            elide: Text.ElideRight
            maximumLineCount: 3
            font.pixelSize: Theme.fontSizeLarge
            color: panel.muted
        }

        ActionPill {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: panel.actionLabel !== ""
            text: panel.actionLabel
            glyphAction: "I.Accept"
            iconsPadManager: panel.iconsPadManager
            styleTokens: panel.styleTokens
            primary: true
            highlighted: panel.focused
            onClicked: panel.actionTriggered()
        }
    }
}

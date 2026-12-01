import QtQuick
import qs.Common
import qs.Widgets
import "../primitives/media"

// Read-only friend presence row. The owning screen maps social.profiles into
// these explicit fields; this component never fetches or edits anything.
Rectangle {
    id: row

    property string name: ""
    property string detail: ""
    property string avatarUrl: ""
    property string presenceText: ""
    property string presenceRole: "neutral"   // "neutral" | "accent" | "primary"
    property bool focused: false
    property var styleTokens: null
    property var motionTokens: null
    property bool screenActive: true

    signal clicked()

    implicitHeight: 64
    radius: Theme.cornerRadius
    color: focused
        ? (styleTokens ? styleTokens.m3SurfaceHigh : Theme.surfaceContainerHigh)
        : "transparent"
    border.width: focused ? 2 : 0
    border.color: styleTokens ? styleTokens.m3Primary : Theme.primary
    Accessible.role: Accessible.ListItem
    Accessible.name: [name, detail, presenceText].filter(part => part !== "").join(". ")
    Accessible.focused: focused

    Row {
        anchors.fill: parent
        anchors.margins: Theme.spacingM
        spacing: Theme.spacingM

        MediaImage {
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            height: 40
            aspectRatio: 1
            radius: 12
            source: row.avatarUrl
            fallbackText: row.name.slice(0, 2).toUpperCase()
            styleTokens: row.styleTokens
            motionTokens: row.motionTokens
            screenActive: row.screenActive
        }

        Column {
            width: Math.max(0, parent.width - 40 - badge.width - Theme.spacingM * 2)
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            StyledText {
                width: parent.width
                text: row.name
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
                color: row.styleTokens ? row.styleTokens.m3OnSurface : Theme.onSurface
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            StyledText {
                width: parent.width
                visible: row.detail !== ""
                text: row.detail
                font.pixelSize: Theme.fontSizeSmall
                color: row.styleTokens ? row.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }

        BadgeChip {
            id: badge
            anchors.verticalCenter: parent.verticalCenter
            visible: row.presenceText !== ""
            text: row.presenceText
            role: row.presenceRole
            compact: true
            styleTokens: row.styleTokens
        }
    }

    TapHandler {
        onTapped: row.clicked()
    }
}

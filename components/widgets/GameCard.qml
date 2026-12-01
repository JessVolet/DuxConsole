pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../primitives/media"
import "../primitives/text"

// Game poster with the title below the artwork, never on top of the slanted
// shape. CarouselView/GamesRail inject index, selected, focused and itemData.
Item {
    id: card

    property int index: 0
    property var itemData: null
    property var styleTokens: null
    property var motionTokens: null
    property bool screenActive: true
    property real coverRatio: 2 / 3
    property real footerHeight: 52
    property int titleLines: 1
    property bool selected: false
    property bool focused: false

    readonly property var game: itemData && typeof itemData === "object" ? itemData : null
    readonly property var badges: Array.isArray(game?.badges) ? game.badges : []

    signal clicked(var itemData)

    implicitHeight: width / coverRatio + footerHeight
    Accessible.role: Accessible.Button
    Accessible.name: [game?.title, game?.subtitle].filter(part => part).join(". ")
    Accessible.ignored: !visible

    MediaImage {
        id: cover
        width: parent.width
        height: width / card.coverRatio
        source: card.game?.cover ?? ""
        shape: "slanted"
        fallbackText: card.game?.title ?? ""
        selected: card.selected
        focused: card.focused
        styleTokens: card.styleTokens
        motionTokens: card.motionTokens
        screenActive: card.screenActive
    }

    Row {
        anchors.left: cover.left
        anchors.top: cover.top
        anchors.margins: Theme.spacingS
        spacing: Theme.spacingXS

        Repeater {
            model: card.badges.slice(0, 2)
            delegate: BadgeChip {
                required property var modelData
                text: modelData.text ?? ""
                iconName: modelData.iconName ?? ""
                role: modelData.role ?? "neutral"
                compact: true
                styleTokens: card.styleTokens
            }
        }
    }

    StyledText {
        id: title
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: cover.bottom
        anchors.topMargin: Theme.spacingS
        text: card.game?.title ?? ""
        font.pixelSize: Theme.fontSizeLarge * 1.2
        font.weight: Font.Bold
        color: card.styleTokens
            ? (card.selected || card.focused ? card.styleTokens.m3OnSurface : card.styleTokens.m3OnSurfaceVariant)
            : (Theme.onSurface)
        elide: Text.ElideRight
        maximumLineCount: card.titleLines
        wrapMode: Text.Wrap
    }

    MetaLine {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: title.bottom
        anchors.topMargin: 2
        items: card.game?.meta ?? []
        styleTokens: card.styleTokens
    }

    TapHandler {
        onTapped: card.clicked(card.itemData)
    }
}

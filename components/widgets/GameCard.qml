pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../primitives/surfaces"

// Presentational launcher card. CarouselView injects index/selected/focused
// and itemData; the launcher owns the view-model fields.
SlantedImage {
    id: card

    property int index: 0
    property var itemData: null

    readonly property var game: itemData && typeof itemData === "object" ? itemData : null

    source: card.game?.cover ?? ""
    fallbackText: ""
    fillMode: Image.PreserveAspectCrop
    showGradientOverlay: true

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.spacingM
        spacing: 2

        StyledText {
            width: parent.width
            text: card.game?.title ?? ""
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Bold
            color: card.styleTokens ? card.styleTokens.onSurfaceColor("card") : (Theme.surfaceText ?? "#F2F4F8")
            maximumLineCount: 2
            wrapMode: Text.Wrap
            elide: Text.ElideRight
        }

        StyledText {
            width: parent.width
            visible: text !== ""
            text: card.game?.subtitle ?? ""
            font.pixelSize: Theme.fontSizeSmall * 0.85
            color: card.styleTokens ? card.styleTokens.onSurfaceColor("card") : (Theme.surfaceText ?? "#F2F4F8")
            opacity: 0.78
            elide: Text.ElideRight
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../primitives/surfaces"

// Top-left game cover card for the Achievements screen. Not reachable by
// D-pad cursor; Y (or clicking/tapping the cover) opens the game picker.
Item {
    id: card

    property var games: []
    property var selectedGame: null
    property var iconsPadManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null

    signal pickerRequested()

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    SlantedImage {
        id: cover
        anchors.fill: parent
        skewAngle: 0
        radius: 24
        source: card.selectedGame?.cover ?? ""
        showGradientOverlay: Boolean(card.selectedGame)
        styleTokens: card.styleTokens
        motionTokens: card.motionTokens
        fallbackText: card.selectedGame ? "" : card.tr("achievements.no_games", "No games yet")

        DCommon.DIcon {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -20
            visible: !cover.hasImage && Boolean(card.selectedGame)
            name: card.iconsPadManager && typeof card.iconsPadManager.resolveUiName === "function"
                ? card.iconsPadManager.resolveUiName("capture_game")
                : ""
            size: 56
            color: card.styleTokens ? card.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theme.spacingL
            spacing: 4
            visible: Boolean(card.selectedGame)

            StyledText {
                width: parent.width
                text: card.selectedGame?.title ?? ""
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                color: cover.hasImage ? "#FFFFFF" : (card.styleTokens ? card.styleTokens.onSurfaceColor("card") : Theme.onSurface)
            }

            StyledText {
                width: parent.width
                text: [
                    card.selectedGame?.consoleName ?? "",
                    (card.selectedGame?.earned ?? 0) + " / " + (card.selectedGame?.total ?? 0) + " (" + (card.selectedGame?.completionPercent ?? 0) + "%)"
                ].filter(p => p !== "").join(" · ")
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeSmall
                color: cover.hasImage ? "#E0E0E0" : (card.styleTokens ? card.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant)
            }
        }

        TapHandler {
            onTapped: {
                if (card.games.length > 0)
                    card.pickerRequested()
            }
        }
    }
}

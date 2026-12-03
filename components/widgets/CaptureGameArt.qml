pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../primitives/surfaces"

// Tall game panel from the mockup: game artwork when the capture belongs to
// a game, placeholder icon otherwise. The screen hides it when the selected
// capture has no associated game.
Item {
    id: panel

    property var entry: null
    property string artworkSource: ""
    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null
    property var i18n: null

    SlantedImage {
        id: artwork
        anchors.fill: parent
        skewAngle: 0
        radius: 24
        source: panel.artworkSource !== "" ? panel.artworkSource : (panel.entry?.gameArtwork ?? "")
        showGradientOverlay: true
        styleTokens: panel.styleTokens
        motionTokens: panel.motionTokens
        fallbackText: ""

        DCommon.DIcon {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -12
            visible: !artwork.hasImage
            name: panel.iconsPadManager && typeof panel.iconsPadManager.resolveUiName === "function" ? panel.iconsPadManager.resolveUiName("capture_game") : ""
            size: 64
            color: panel.styleTokens ? panel.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
        }

        StyledText {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theme.spacingM
            text: panel.entry?.game ?? ""
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: panel.styleTokens ? panel.styleTokens.onSurfaceColor("card") : Theme.onSurface
        }
    }
}

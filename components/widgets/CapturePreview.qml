pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../primitives/surfaces"
import "../primitives/text"

// Large capture stage with the metadata overlay from the mockup: title,
// game · date · kind and album/favorite. Used by the Captures screen and,
// with interactive disabled, by the expanded modal.
Item {
    id: preview

    property var entry: null
    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null
    property var i18n: null
    property bool interactive: true

    signal expandRequested()

    readonly property string kind: entry?.kind ?? "screenshot"

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function kindText(kind) {
        return tr("captures.kind." + kind, kind)
    }

    SlantedImage {
        id: artwork
        anchors.fill: parent
        skewAngle: 0
        radius: 24
        source: preview.entry?.previewArtwork ?? preview.entry?.artwork ?? ""
        showGradientOverlay: Boolean(preview.entry)
        styleTokens: preview.styleTokens
        motionTokens: preview.motionTokens
        fallbackText: preview.entry ? preview.tr("captures.unavailable", "Preview unavailable") : preview.tr("captures.empty", "No captures yet")

        DCommon.DIcon {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -30
            visible: !artwork.hasImage && Boolean(preview.entry)
            name: preview.iconsPadManager && typeof preview.iconsPadManager.resolveUiName === "function"
                ? preview.iconsPadManager.resolveUiName(preview.kind === "recording" ? "capture_video" : preview.kind === "replay" ? "capture_replay" : "capture_screenshot")
                : ""
            size: 64
            color: preview.styleTokens ? preview.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theme.spacingXL
            spacing: Theme.spacingXS
            visible: Boolean(preview.entry)

            DisplayTitle {
                width: parent.width
                text: preview.entry?.title ?? ""
                elide: Text.ElideRight
                styleTokens: preview.styleTokens
            }

            StyledText {
                width: parent.width
                text: [preview.entry?.game ?? "", preview.entry?.when ?? "", preview.kindText(preview.kind)].filter(part => part !== "").join(" · ")
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeMedium
                color: preview.styleTokens ? preview.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
            }

            StyledText {
                width: parent.width
                visible: text !== ""
                text: [
                    (preview.entry?.album ?? "") !== "" ? preview.tr("captures.album", "Album") + ": " + preview.entry.album : "",
                    preview.entry?.favorite === true ? preview.tr("captures.favorite", "Favorite") : ""
                ].filter(part => part !== "").join(" · ")
                elide: Text.ElideRight
                font.pixelSize: Theme.fontSizeSmall
                color: preview.styleTokens ? preview.styleTokens.accentColor : Theme.primary
            }
        }

        TapHandler {
            enabled: preview.interactive && Boolean(preview.entry)
            onTapped: preview.expandRequested()
        }
    }
}

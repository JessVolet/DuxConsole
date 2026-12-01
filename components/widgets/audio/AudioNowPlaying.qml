pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../../../core/interaction"
import "../../primitives/media"

// Compact now-playing card for the Sound screen. X expands the full player;
// A toggles playback and LT/RT skip tracks.
Item {
    id: card

    property var mediaService: null
    property var iconsPadManager: null
    property var layerManager: null
    property var navigationManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property string zoneId: "sound-media"
    property string layerName: "dashboard"
    property bool defaultFocus: false
    property bool hiddenVisual: false

    readonly property alias focusZone: zone
    readonly property bool hasPlayer: Boolean(mediaService?.hasPlayer)
    readonly property bool isPlaying: Boolean(mediaService?.isPlaying)
    readonly property string trackTitle: mediaService?.title || tr("media.idle_body", "No active media player")
    readonly property string trackSubtitle: {
        if (!hasPlayer)
            return tr("media.idle_subtitle", "MPRIS")
        const parts = []
        if (mediaService.artist)
            parts.push(mediaService.artist)
        if (mediaService.album)
            parts.push(mediaService.album)
        return parts.length > 0
            ? parts.join(" · ")
            : (mediaService.identity || tr("media.idle_subtitle", "MPRIS"))
    }

    signal expandRequested()

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    implicitHeight: 112
    opacity: hiddenVisual ? 0 : 1

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: card.styleTokens ? card.styleTokens.m3SurfaceLow : Theme.surfaceContainerLow
    }

    FocusZone {
        id: zone
        anchors.fill: parent
        zoneId: card.zoneId
        layerName: card.layerName
        layerManager: card.layerManager
        navigationManager: card.navigationManager
        defaultFocus: card.defaultFocus
        showFocusRing: false
        subItemCount: card.hasPlayer ? 2 : 0
        actionHints: [
            { action: "I.Action", labelKey: "media.expand", fallback: "Open player" },
            { action: "I.Accept", labelKey: card.isPlaying ? "media.pause" : "media.play", fallback: card.isPlaying ? "Pause" : "Play" },
            { action: "I.ActionOption.L", labelKey: "media.prev", fallback: "Previous" },
            { action: "I.ActionOption.R", labelKey: "media.next", fallback: "Next" }
        ]

        onActivated: card.mediaService?.togglePlaying()
        onSecondaryTriggered: card.expandRequested()
        onSubItemCycled: (index, delta) => {
            if (delta < 0)
                card.mediaService?.previous()
            else
                card.mediaService?.next()
        }

        TapHandler {
            enabled: !zone.inert
            onTapped: {
                zone.requestZoneFocus()
                card.expandRequested()
            }
        }
    }

    Row {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.spacingM
        spacing: Theme.spacingM

        MediaImage {
            anchors.verticalCenter: parent.verticalCenter
            width: 56
            height: 56
            aspectRatio: 1
            radius: 12
            source: card.mediaService?.artUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            styleTokens: card.styleTokens
            motionTokens: card.motionTokens

            DCommon.DIcon {
                anchors.centerIn: parent
                visible: parent.source.toString() === ""
                name: card.iconsPadManager ? card.iconsPadManager.resolveUiName("music_note") : ""
                size: 22
                color: card.styleTokens ? card.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
            }
        }

        Column {
            width: Math.max(0, parent.width - 56 - controls.width - Theme.spacingM * 2)
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            StyledText {
                width: parent.width
                text: card.trackTitle
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Bold
                color: card.styleTokens ? card.styleTokens.m3OnSurface : Theme.onSurface
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            StyledText {
                width: parent.width
                text: card.trackSubtitle
                font.pixelSize: Theme.fontSizeSmall
                color: card.styleTokens ? card.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }

        Row {
            id: controls
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacingXS

            TransportButton {
                iconName: card.iconsPadManager?.resolveUiName("media_prev") ?? ""
                enabled: card.hasPlayer && card.mediaService?.canGoPrevious === true
                styleTokens: card.styleTokens
                onClicked: card.mediaService?.previous()
            }

            TransportButton {
                iconName: card.iconsPadManager?.resolveUiName(card.isPlaying ? "media_pause" : "media_play") ?? ""
                enabled: card.hasPlayer && card.mediaService?.canTogglePlaying === true
                styleTokens: card.styleTokens
                primary: true
                onClicked: card.mediaService?.togglePlaying()
            }

            TransportButton {
                iconName: card.iconsPadManager?.resolveUiName("media_next") ?? ""
                enabled: card.hasPlayer && card.mediaService?.canGoNext === true
                styleTokens: card.styleTokens
                onClicked: card.mediaService?.next()
            }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.spacingM
        height: 4
        radius: 2
        color: card.styleTokens ? card.styleTokens.m3OutlineVariant : Theme.outlineVariant

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, card.mediaService?.progress ?? 0))
            height: parent.height
            radius: 2
            color: card.styleTokens ? card.styleTokens.m3Primary : Theme.primary
        }
    }
}

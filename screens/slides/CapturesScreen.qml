pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import "../../core/shell"
import "../../components/primitives/surfaces"
import "../../components/widgets"
import "../modals"

// Captures screen wired to dconsole via CaptureService: metadata preview
// (X expands), command column, game art when applicable and the L gallery
// (Y options).
ScreenBase {
    id: root
    screenId: "captures"
    title: root.tr("nav.captures", "Captures")

    readonly property var captureModel: root.captureService ? root.captureService.entries : []
    readonly property bool daemonConnected: root.captureService ? root.captureService.connected : false
    readonly property bool recording: root.captureService ? root.captureService.recording : false
    readonly property bool replayEnabled: root.captureService ? root.captureService.replayActive : false
    readonly property string lastError: root.captureService ? root.captureService.lastError : ""

    screenActionHints: {
        const hints = []
        if (gallery.selectedTarget) {
            hints.push({
                action: "I.Accept",
                labelKey: gallery.selectedTarget.isVideo ? "captures.play" : "captures.expand",
                fallback: gallery.selectedTarget.isVideo ? "Play" : "Expand"
            })
            hints.push({ action: "I.Options", labelKey: "captures.options", fallback: "Capture options" })
        }
        if (gallery.model.length > 1) {
            hints.push({ action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle" })
            hints.push({ action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Cycle" })
        }
        return hints
    }

    function handleScreenAction(action, payload) {
        if (action === "I.ActionOption.L") {
            gallery.step(-1)
            return true
        }
        if (action === "I.ActionOption.R") {
            gallery.step(1)
            return true
        }
        if (action === "I.Accept" || action === "I.Select") {
            if (gallery.selectedTarget)
                root.layerManager?.push("capture-expanded")
            return true
        }
        if (action === "I.Options") {
            if (gallery.selectedTarget)
                root.layerManager?.push("capture-options")
            return true
        }
        return false
    }

    function toggleFavorite(entry) {
        if (!entry || !root.captureService)
            return
        root.captureService.setFavorite(entry.id, !entry.favorite)
    }

    function cycleAlbum(entry) {
        if (!entry || !root.captureService)
            return
        const base = ["Juegos", "Escritorio", "Varios"]
        const serviceAlbums = (root.captureService.albums ?? []).map(item => item.name).filter(name => name !== "")
        const albums = []
        for (const name of serviceAlbums.concat(base)) {
            if (albums.indexOf(name) < 0)
                albums.push(name)
        }
        const index = albums.indexOf(entry.album)
        const nextAlbum = albums[(index + 1 + albums.length) % albums.length]
        root.captureService.setAlbum(entry.id, nextAlbum)
    }

    Item {
        id: pageLayout
        anchors.fill: parent
        anchors.leftMargin: root.width * 0.024
        anchors.rightMargin: root.width * 0.024

        SlantedSurface {
            id: previewCard
            anchors.left: parent.left
            anchors.right: actionsPanel.left
            anchors.rightMargin: Theme.spacingL
            anchors.top: parent.top
            height: Math.max(260, parent.height - gallery.tileHeight - gallery.spacing - gallery.backdropPad)
            role: "card"
            skewAngle: 0
            radius: 24
            surfaceOpacity: 0.68
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens

            CapturePreview {
                id: preview
                anchors.fill: parent
                anchors.margins: Theme.spacingM
                entry: gallery.selectedTarget
                iconsPadManager: root.iconsPadManager
                styleTokens: root.styleTokens
                motionTokens: root.motionTokens
                i18n: root.i18n
                onExpandRequested: root.layerManager?.push("capture-expanded")
            }
        }

        CaptureGameArt {
            id: gameArt
            anchors.right: parent.right
            anchors.rightMargin: gallery.effectiveSideTileWidth + gallery.spacing * 2
            anchors.top: previewCard.top
            width: actionsPanel.width
            height: Math.max(180, previewCard.height - actionsPanel.height - Theme.spacingM)
            visible: Boolean(gallery.selectedTarget?.game)
            entry: gallery.selectedTarget
            artworkSource: root.captureService ? root.captureService.gameArtwork(gallery.selectedTarget?.gameId) : ""
            iconsPadManager: root.iconsPadManager
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            i18n: root.i18n
        }

        CaptureActions {
            id: actionsPanel
            anchors.right: parent.right
            anchors.rightMargin: gallery.effectiveSideTileWidth + gallery.spacing * 2
            anchors.bottom: previewCard.bottom
            width: Math.min(340, Math.max(260, parent.width * 0.22))
            height: actionsPanel.implicitHeight
            connected: root.daemonConnected
            recording: root.recording
            replayEnabled: root.replayEnabled
            lastError: root.lastError
            layerManager: root.layerManager
            navigationManager: root.navigationManager
            iconsPadManager: root.iconsPadManager
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            i18n: root.i18n
            onScreenshotRequested: root.captureService?.takeScreenshot()
            onRecordToggleRequested: root.captureService?.toggleRecording()
            onReplayRequested: root.captureService?.saveReplay()
        }

        CaptureLCarousel {
            id: gallery
            anchors.fill: parent
            model: root.captureModel
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            i18n: root.i18n
            iconsPadManager: root.iconsPadManager
            onSelectedTargetChanged: {
                const gameId = selectedTarget?.gameId ?? 0
                if (gameId > 0)
                    root.captureService?.fetchGameArtwork(gameId)
            }
        }
    }

    CaptureOptionsModal {
        sourceItem: gallery.selectedTileItem ?? previewCard
        entry: gallery.selectedTarget
        connected: root.daemonConnected
        layerManager: root.layerManager
        navigationManager: root.navigationManager
        iconsPadManager: root.iconsPadManager
        styleTokens: root.styleTokens
        motionTokens: root.motionTokens
        i18n: root.i18n
        onActionInvoked: action => {
            const entry = gallery.selectedTarget
            if (!entry)
                return
            if (action === "favorite")
                root.toggleFavorite(entry)
            else if (action === "album")
                root.cycleAlbum(entry)
            else if (action === "delete") {
                root.captureService?.deleteCapture(entry.id)
                if (root.layerManager?.topLayer === "capture-options")
                    root.layerManager.pop()
            }
        }
    }

    CaptureExpandedModal {
        id: expandedModal
        entry: gallery.selectedTarget
        layerManager: root.layerManager
        navigationManager: root.navigationManager
        iconsPadManager: root.iconsPadManager
        styleTokens: root.styleTokens
        motionTokens: root.motionTokens
        i18n: root.i18n
        onOptionsRequested: root.layerManager?.push("capture-options")
    }
}

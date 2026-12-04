pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import "../../core/shell"
import "../../components/widgets"

// Library screen: Hero showcase (~68%), vertical game actions FocusZone (~30%),
// and full-width horizontal poster carousel FocusZone at the bottom.
// LT/RT cycle the active filter (Recent -> Installed -> Favorites -> All).
ScreenBase {
    id: root

    screenId: "library"
    title: root.tr("nav.library", "Library")

    readonly property var filters: ["installed", "recent", "favorites", "all"]
    readonly property string activeFilter: root.libraryService ? root.libraryService.activeFilter : "installed"
    readonly property bool daemonConnected: root.libraryService ? root.libraryService.connected : false
    readonly property var selectedGame: carousel.selectedGame

    property string selectedProfileId: ""

    readonly property string activeFilterLabel: {
        switch (activeFilter) {
        case "recent": return root.tr("library.filter_recent", "Recent")
        case "installed": return root.tr("library.filter_installed", "Installed")
        case "favorites": return root.tr("library.filter_favorites", "Favorites")
        case "all": return root.tr("library.filter_all", "All")
        default: return activeFilter
        }
    }

    function _cycleFilter(delta) {
        if (!root.libraryService)
            return
        const idx = filters.indexOf(activeFilter)
        const base = idx >= 0 ? idx : 0
        const next = filters[(base + delta + filters.length) % filters.length]
        root.libraryService.setFilter(next)
    }

    function handleScreenAction(action, payload) {
        if (action === "I.Select") {
            _cycleFilter(1)
            return true
        }
        if (action === "I.ActionOption.L") {
            carousel.step(-1)
            return true
        }
        if (action === "I.ActionOption.R") {
            carousel.step(1)
            return true
        }
        if (carousel.active) {
            if (action === "I.Dpad.Left") {
                carousel.step(-1)
                return true
            }
            if (action === "I.Dpad.Right") {
                carousel.step(1)
                return true
            }
            if (action === "I.Dpad.Up") {
                actionsPanel.requestZoneFocus()
                return true
            }
        } else if (actionsPanel.active) {
            if (action === "I.Dpad.Up") {
                actionsPanel.step(-1)
                return true
            }
            if (action === "I.Dpad.Down") {
                if (!actionsPanel.step(1))
                    carousel.requestZoneFocus()
                return true
            }
            if (action === "I.Dpad.Left") {
                carousel.requestZoneFocus()
                return true
            }
        }
        return false
    }

    Item {
        id: pageLayout
        anchors.fill: parent
        anchors.leftMargin: root.width * 0.024
        anchors.rightMargin: root.width * 0.024

        LibraryHero {
            id: hero
            anchors.left: parent.left
            anchors.right: actionsPanel.left
            anchors.rightMargin: Theme.spacingL
            anchors.top: parent.top
            height: Math.max(280, parent.height - carousel.implicitHeight - Theme.spacingL)
            game: root.selectedGame
            activeSessionGameId: root.libraryService ? root.libraryService.activeSessionGameId : 0
            launching: root.libraryService ? root.libraryService.launching : false
            launchingGameId: root.libraryService ? root.libraryService.launchingGameId : 0
            filterLabel: root.activeFilterLabel
            iconsPadManager: root.iconsPadManager
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            i18n: root.i18n
        }

        LibraryActions {
            id: actionsPanel
            anchors.right: parent.right
            anchors.verticalCenter: hero.verticalCenter
            width: Math.min(360, Math.max(260, parent.width * 0.28))
            defaultFocus: true
            layerManager: root.layerManager
            navigationManager: root.navigationManager
            styleTokens: root.styleTokens
            iconsPadManager: root.iconsPadManager
            i18n: root.i18n
            downTarget: carousel
            game: root.selectedGame
            connected: root.daemonConnected
            syncing: root.libraryService ? root.libraryService.syncing : false
            launching: root.libraryService ? root.libraryService.launching : false
            onPlayRequested: {
                if (root.selectedGame && root.libraryService)
                    root.libraryService.launch(root.selectedGame.gameId, root.selectedProfileId)
            }
            onFavoriteRequested: {
                if (root.selectedGame && root.libraryService)
                    root.libraryService.toggleFavorite(root.selectedGame.gameId)
            }
            onDetailsRequested: {
                if (root.selectedGame && root.libraryService) {
                    root.libraryService.fetchDetail(root.selectedGame.gameId)
                    root.controllerService?.listProfiles()
                    root.layerManager?.push("game-detail")
                }
            }
            onSyncRequested: {
                if (root.libraryService)
                    root.libraryService.sync([])
            }
        }

        LibraryPosterCarousel {
            id: carousel
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            layerManager: root.layerManager
            navigationManager: root.navigationManager
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            i18n: root.i18n
            upTarget: actionsPanel
            gamesModel: root.libraryService ? root.libraryService.gamesModel : null
            connected: root.daemonConnected
            syncing: root.libraryService ? root.libraryService.syncing : false
            onLaunchRequested: gameId => {
                if (root.libraryService)
                    root.libraryService.launch(gameId, root.selectedProfileId)
            }
            onSyncRequested: {
                if (root.libraryService)
                    root.libraryService.sync([])
            }
        }
    }

    GameDetailModal {
        id: detailModal
        sourceItem: actionsPanel
        game: root.selectedGame
        detail: root.libraryService ? root.libraryService.currentDetail : null
        detailLoading: root.libraryService ? root.libraryService.detailLoading : false
        profiles: root.controllerService ? root.controllerService.profiles : []
        selectedProfileId: root.selectedProfileId
        connected: root.daemonConnected
        launching: root.libraryService ? root.libraryService.launching : false
        layerManager: root.layerManager
        navigationManager: root.navigationManager
        iconsPadManager: root.iconsPadManager
        styleTokens: root.styleTokens
        motionTokens: root.motionTokens
        i18n: root.i18n
        onProfileSelected: profileId => { root.selectedProfileId = profileId }
        onLaunchRequested: (gameId, profileId) => {
            root.layerManager?.pop()
            if (root.libraryService)
                root.libraryService.launch(gameId, profileId)
        }
    }
}

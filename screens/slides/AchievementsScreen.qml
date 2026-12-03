pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import "../../core/shell"
import "../../components/widgets"
import "../modals"

// RetroAchievements screen:
// - Left column: game cover (opens game picker carousel) + selected achievement metadata
// - Right column: virtualized badge grid navigated freely with D-pad (no LT/RT)
// - X pins/unpins the selected achievement to Home; Y opens the game picker.
ScreenBase {
    id: root
    screenId: "achievements"
    title: root.tr("nav.achievements", "Achievements")

    readonly property var gamesModel: root.achievementService ? root.achievementService.games : []
    readonly property var selectedGame: root.achievementService ? root.achievementService.selectedGame : null
    readonly property var achievementsModel: root.achievementService ? root.achievementService.achievements : []
    readonly property bool daemonConnected: root.achievementService ? root.achievementService.connected : false
    readonly property string lastError: root.achievementService ? root.achievementService.lastError : ""
    readonly property string pinnedKey: {
        const pinned = root.achievementService?.pinnedAchievement
        if (!pinned || Number(pinned.gameId ?? 0) !== Number(root.selectedGame?.gameId ?? 0))
            return ""
        return String(pinned.key ?? "")
    }

    function openGamePicker() {
        if (root.gamesModel.length > 0)
            root.layerManager?.push("achievement-game-picker")
    }

    Item {
        id: pageLayout
        anchors.fill: parent
        anchors.leftMargin: root.width * 0.024
        anchors.rightMargin: root.width * 0.024

        readonly property real leftColumnWidth: Math.min(340, Math.max(260, width * 0.24))

        AchievementGameCard {
            id: gameCover
            anchors.left: parent.left
            anchors.top: parent.top
            width: pageLayout.leftColumnWidth
            height: width
            games: root.gamesModel
            selectedGame: root.selectedGame
            iconsPadManager: root.iconsPadManager
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            i18n: root.i18n
            onPickerRequested: root.openGamePicker()
        }

        AchievementInfoPanel {
            id: infoPanel
            anchors.left: parent.left
            anchors.top: gameCover.bottom
            anchors.topMargin: Theme.spacingM
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spacingM
            width: pageLayout.leftColumnWidth
            achievement: badgeGrid.selectedTarget
            game: root.selectedGame
            pinned: root.pinnedKey !== "" && root.pinnedKey === (badgeGrid.selectedTarget?.key ?? "")
            connected: root.daemonConnected
            lastError: root.lastError
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            iconsPadManager: root.iconsPadManager
            i18n: root.i18n
        }

        AchievementBadgeGrid {
            id: badgeGrid
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spacingM
            width: Math.min(500, Math.max(360, pageLayout.width * 0.34))
            model: root.achievementsModel
            pinnedKey: root.pinnedKey
            defaultFocus: true
            layerManager: root.layerManager
            navigationManager: root.navigationManager
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            iconsPadManager: root.iconsPadManager
            i18n: root.i18n
            onPinToggleRequested: entry => root.achievementService?.togglePinAchievement(entry, root.selectedGame)
            onGamePickerRequested: root.openGamePicker()
        }
    }

    AchievementGamePicker {
        sourceItem: gameCover
        games: root.gamesModel
        selectedGameId: root.selectedGame?.gameId ?? 0
        layerManager: root.layerManager
        navigationManager: root.navigationManager
        iconsPadManager: root.iconsPadManager
        styleTokens: root.styleTokens
        motionTokens: root.motionTokens
        i18n: root.i18n
        onGameSelected: gameId => root.achievementService?.selectGame(gameId, false, true)
    }
}

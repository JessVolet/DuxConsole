import QtQuick
import qs.Common
import "../../../core/interaction"
import "../../../components/primitives/buttons"
import "../../../components/primitives/text"
import "../../../components/widgets"

// Home content shown when no tracked game session is active. It only assembles
// widgets over LibraryService data; launching is delegated to the screen.
Item {
    id: root

    property var libraryService: null
    property var i18n: null
    property var styleTokens: null
    property var motionTokens: null
    property var iconsPadManager: null
    property var layerManager: null
    property var navigationManager: null
    property bool compact: false
    property string errorText: ""

    signal launchRequested(int gameId)
    signal quickplayRequested(int index)

    readonly property var heroGame: libraryService ? libraryService.heroGame : null
    readonly property var quickplayEntries: libraryService ? libraryService.quickplayEntries : []
    readonly property var primaryGames: libraryService
        ? (libraryService.continuePlaying.length > 0 ? libraryService.continuePlaying : libraryService.mostPlayed)
        : []
    readonly property var favoriteGames: libraryService ? libraryService.favorites : []
    readonly property bool quickplayShelf: quickplayEntries.length > 0
    readonly property var secondaryGames: quickplayShelf ? [] : favoriteGames
    readonly property var secondaryItems: quickplayShelf
        ? quickplayCards(quickplayEntries)
        : gameCards(secondaryGames)
    readonly property int heroQuickplayIndex: (!heroGame && quickplayEntries.length > 0) ? 0 : -1
    readonly property bool heroAvailable: heroGame !== null || heroQuickplayIndex >= 0
    readonly property bool loading: libraryService ? (libraryService.phase === "loading" && !libraryService.ready) : false
    readonly property bool failed: libraryService ? libraryService.phase === "error" : false
    readonly property bool empty: libraryService ? libraryService.empty && quickplayEntries.length === 0 : true
    readonly property bool hasContent: !loading && !failed && (heroAvailable || primaryGames.length > 0
        || secondaryGames.length > 0 || quickplayEntries.length > 0)

    readonly property string heroTitle: heroGame
        ? String(heroGame.title ?? "")
        : (heroQuickplayIndex >= 0 ? String(quickplayEntries[0]?.label ?? "") : tr("launcher.empty_title", "No games yet"))
    readonly property var heroMetadata: {
        if (heroGame)
            return [gameMeta(heroGame)]
        if (heroQuickplayIndex >= 0)
            return [tr("launcher.quickplay_meta", "RetroArch")]
        return []
    }

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    function coverUrl(path) {
        const value = String(path ?? "")
        if (value === "")
            return ""
        if (value.startsWith("http://") || value.startsWith("https://") || value.startsWith("file://"))
            return value
        return "file://" + value
    }

    function playtimeText(seconds) {
        const total = Math.max(0, Math.floor(Number(seconds) || 0))
        if (total < 60)
            return ""
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor((total % 3600) / 60)
        if (hours <= 0)
            return minutes + " " + tr("launcher.minutes", "min")
        return hours + " " + tr("launcher.hours", "h")
            + (minutes > 0 ? " " + minutes + " " + tr("launcher.minutes", "min") : "")
    }

    function gameMeta(game) {
        if (!game)
            return ""
        const parts = []
        if (game.platform)
            parts.push(String(game.platform))
        const playtime = playtimeText(game.playtime_sec)
        if (playtime !== "")
            parts.push(playtime)
        return parts.join(" · ")
    }

    function gameCard(game) {
        return {
            id: String(game.id ?? ""),
            title: String(game.title ?? ""),
            subtitle: gameMeta(game),
            cover: coverUrl(game.cover_path)
        }
    }

    function gameCards(games) {
        const cards = []
        for (let i = 0; i < games.length; i++)
            cards.push(gameCard(games[i]))
        return cards
    }

    function quickplayCards(entries) {
        const cards = []
        for (let i = 0; i < entries.length; i++) {
            const entry = entries[i]
            cards.push({
                id: "qp:" + i,
                title: String(entry.label ?? ""),
                subtitle: entry.resumable === true
                    ? tr("launcher.quickplay_resume", "Resume")
                    : tr("launcher.quickplay_meta", "RetroArch"),
                cover: coverUrl(entry.screenshot?.path ?? ""),
                quickplayIndex: i
            })
        }
        return cards
    }

    function _launchHero() {
        if (heroGame) {
            root.launchRequested(Number(heroGame.id))
            return
        }
        if (heroQuickplayIndex >= 0)
            root.quickplayRequested(heroQuickplayIndex)
    }

    function _launchCard(item) {
        if (!item)
            return
        if (item.quickplayIndex !== undefined) {
            root.quickplayRequested(item.quickplayIndex)
            return
        }
        root.launchRequested(Number(item.id))
    }

    function libraryErrorText() {
        const error = String(root.libraryService?.lastError ?? "")
        return root.tr("launcher.errors." + error, error || root.tr("launcher.error_body", "Check dconsole and try again."))
    }

    Column {
        id: leftColumn
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.topMargin: Theme.spacingS
        width: root.compact ? parent.width : parent.width * 0.68
        spacing: Theme.spacingL
        visible: root.hasContent

        FocusZone {
            id: heroZone
            width: parent.width
            height: heroContent.implicitHeight
            showFocusRing: false
            defaultFocus: true
            enabled: root.heroAvailable
            actionHints: root.heroAvailable ? [
                { action: "I.Accept", labelKey: "launcher.hint_play", fallback: "Play" }
            ] : []
            onActivated: root._launchHero()

            SessionHero {
                id: heroContent
                width: parent.width
                scaleFactor: root.compact ? 0.42 : 0.55
                styleTokens: root.styleTokens
                fallbackTitle: root.tr("launcher.empty_title", "No games yet")
                session: ({ title: root.heroTitle, metadata: root.heroMetadata })

                ActionPill {
                    visible: root.heroAvailable
                    text: root.heroQuickplayIndex >= 0
                        ? root.tr("launcher.resume", "Resume")
                        : root.tr("launcher.play", "Play")
                    glyphAction: "I.Accept"
                    iconsPadManager: root.iconsPadManager
                    styleTokens: root.styleTokens
                    primary: true
                    highlighted: heroZone.active
                    onClicked: root._launchHero()
                }
            }
        }

        GameShelf {
            id: primaryShelf
            width: parent.width
            title: (root.libraryService && root.libraryService.continuePlaying.length > 0)
                ? root.tr("launcher.continue", "Continue playing")
                : root.tr("launcher.most_played", "Most played")
            badgeText: String(root.primaryGames.length)
            items: root.gameCards(root.primaryGames)
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            onLaunchRequested: item => root._launchCard(item)
        }

        GameShelf {
            id: secondaryShelf
            width: parent.width
            visible: root.hasContent && !root.compact && root.secondaryItems.length > 0
            title: root.quickplayShelf
                ? root.tr("launcher.quickplay", "RetroArch recent")
                : root.tr("launcher.favorites", "Favorites")
            badgeText: String(root.secondaryItems.length)
            items: root.secondaryItems
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            onLaunchRequested: item => root._launchCard(item)
        }
    }

    Column {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: Theme.spacingS
        width: Math.min(300, parent.width * 0.26)
        spacing: Theme.spacingM
        visible: !root.compact && root.hasContent

        WindowInfoCard {
            width: parent.width
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            label: root.tr("launcher.total_games", "Games")
            value: root.libraryService ? String(root.libraryService.totalGames) : "0"
            prominent: true
        }

        WindowInfoCard {
            width: parent.width
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            label: root.tr("launcher.total_playtime", "Played")
            value: root.libraryService ? (root.playtimeText(root.libraryService.totalPlaytimeSec)
                || ("0 " + root.tr("launcher.minutes", "min"))) : ""
        }

        WindowInfoCard {
            width: parent.width
            visible: root.favoriteGames.length > 0
            styleTokens: root.styleTokens
            motionTokens: root.motionTokens
            label: root.tr("launcher.favorites", "Favorites")
            value: String(root.favoriteGames.length)
        }
    }

    Column {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.6, 640)
        spacing: Theme.spacingM
        visible: root.loading || root.failed || root.empty

        SectionTitle {
            width: parent.width
            styleTokens: root.styleTokens
            titleSize: Theme.fontSizeLarge
            title: root.loading
                ? root.tr("launcher.loading", "Loading library…")
                : (root.failed
                    ? root.tr("launcher.error_title", "Could not load the library")
                    : root.tr("launcher.empty_title", "No games yet"))
        }

        StatusMessage {
            width: parent.width
            visible: text !== ""
            styleTokens: root.styleTokens
            text: root.failed
                ? root.libraryErrorText()
                : (root.empty ? root.tr("launcher.empty_body", "Sync your library in dconsole to see games here.") : "")
        }
    }

    StatusMessage {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: Math.min(parent.width * 0.55, 540)
        visible: root.errorText !== ""
        text: root.errorText
        styleTokens: root.styleTokens
    }
}

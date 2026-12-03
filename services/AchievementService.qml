import QtQuick

// RetroAchievements model for the Achievements screen. dconsole is the only
// source: ra.games lists games with progress and ra.game_achievements returns
// cached local badge and cover paths, which are cached per gameId.
Item {
    id: service
    visible: false

    property var bridge: null
    property var stateStore: null
    property bool live: false
    property int gameLimit: 50

    readonly property bool connected: bridge ? bridge.connected : false
    property bool loading: false
    property string lastError: ""
    property var games: []
    property int selectedGameId: 0
    property int activeSessionGameId: 0
    property bool _manualGameSelection: false
    property var selectedGame: null
    property var achievements: []
    property var pinnedAchievement: null

    property int _gamesSeq: 0
    property int _detailSeq: 0
    property var _gameDetailsCache: ({})
    property var _badgeCache: ({})
    readonly property string _pinStateKey: "achievements.pinned"

    Component.onCompleted: _loadPinned()
    onStateStoreChanged: _loadPinned()

    onLiveChanged: {
        if (live && connected)
            refresh()
    }

    onConnectedChanged: {
        if (connected && live)
            refresh()
        else if (!connected)
            lastError = "dconsole_unavailable"
    }

    function _loadPinned() {
        if (!stateStore || typeof stateStore.readValue !== "function")
            return
        const saved = stateStore.readValue(_pinStateKey, null)
        if (saved && typeof saved === "object" && saved.key)
            pinnedAchievement = saved
    }

    function _savePinned(entry) {
        if (!stateStore || typeof stateStore.writeValue !== "function")
            return
        stateStore.writeValue(_pinStateKey, entry)
    }

    function isPinned(achievement, gameId) {
        if (!pinnedAchievement || !achievement)
            return false
        const targetGameId = Number(gameId ?? selectedGame?.gameId ?? 0)
        return pinnedAchievement.key === achievement.key && Number(pinnedAchievement.gameId ?? 0) === targetGameId
    }

    function togglePinAchievement(achievement, game) {
        if (!achievement)
            return
        const targetGame = game ?? selectedGame
        const gid = Number(targetGame?.gameId ?? selectedGameId ?? 0)
        if (isPinned(achievement, gid)) {
            pinnedAchievement = null
            _savePinned(null)
            return
        }
        const entry = {
            id: Number(achievement.id ?? 0),
            key: String(achievement.key ?? ""),
            gameId: gid,
            gameTitle: String(targetGame?.title ?? ""),
            title: String(achievement.title ?? ""),
            description: String(achievement.description ?? ""),
            points: Number(achievement.points ?? 0),
            icon: String(achievement.icon ?? ""),
            unlocked: achievement.unlocked === true,
            earned: Number(targetGame?.earned ?? 0),
            total: Number(targetGame?.total ?? 0)
        }
        pinnedAchievement = entry
        _savePinned(entry)
    }

    function refresh() {
        if (!live)
            return
        if (!connected) {
            lastError = "dconsole_unavailable"
            return
        }
        const seq = ++service._gamesSeq
        service.loading = true
        let gamesLoaded = false
        let sessionLoaded = false
        let sessionInfo = null

        function maybePickInitialGame() {
            if (!gamesLoaded || !sessionLoaded || seq !== service._gamesSeq)
                return
            const list = service.games
            if (list.length === 0) {
                service.loading = false
                service.selectedGameId = 0
                service.selectedGame = null
                service.achievements = []
                return
            }
            const sessionGameId = service._matchSessionGameId(sessionInfo, list)
            service.activeSessionGameId = sessionGameId
            let targetId = 0
            if (sessionGameId > 0 && !service._manualGameSelection)
                targetId = sessionGameId
            else if (list.some(g => g.gameId === service.selectedGameId))
                targetId = service.selectedGameId
            else if (sessionGameId > 0)
                targetId = sessionGameId
            else
                targetId = list[0].gameId
            service.selectGame(targetId, true)
        }

        bridge.sendCommand("session.current", null, (ok, data) => {
            if (seq !== service._gamesSeq)
                return
            sessionLoaded = true
            if (ok && data && typeof data === "object")
                sessionInfo = data
            maybePickInitialGame()
        })

        bridge.sendCommand("ra.games", { count: service.gameLimit, offset: 0 }, (ok, data, error) => {
            if (seq !== service._gamesSeq)
                return
            gamesLoaded = true
            if (!ok) {
                service.loading = false
                service.lastError = error || "ra_unavailable"
                return
            }
            service.lastError = ""
            service.games = service._normalizeGames(data)
            maybePickInitialGame()
        })
    }

    function _matchSessionGameId(sessionInfo, gamesList) {
        if (!sessionInfo || !Array.isArray(gamesList) || gamesList.length === 0)
            return 0
        const activeSession = sessionInfo.active === true ? sessionInfo.session : null
        const candidateIds = [
            Number(activeSession?.ra_game_id ?? 0),
            Number(activeSession?.game_id ?? 0),
            sessionInfo.active === true ? Number(sessionInfo.ra_rich_presence?.game_id ?? 0) : 0
        ]
        for (const cid of candidateIds) {
            if (cid > 0 && gamesList.some(g => g.gameId === cid))
                return cid
        }
        const sessionTitle = String(activeSession?.game_title ?? activeSession?.title ?? "").toLowerCase().trim()
        if (sessionTitle !== "") {
            const byTitle = gamesList.find(g => g.title.toLowerCase().trim() === sessionTitle)
            if (byTitle)
                return byTitle.gameId
        }
        return 0
    }

    function selectGame(gameId, forceRefresh, isManual) {
        const id = Number(gameId ?? 0)
        if (id <= 0)
            return
        if (isManual === true)
            _manualGameSelection = true
        selectedGameId = id
        const summary = games.find(g => g.gameId === id) ?? null
        const cached = _gameDetailsCache[String(id)]
        if (cached && !forceRefresh) {
            selectedGame = cached.game
            achievements = cached.achievements
            loading = false
            return
        }
        if (summary)
            selectedGame = summary
        if (!connected)
            return
        const seq = ++service._detailSeq
        loading = true
        bridge.sendCommand("ra.game_achievements", { game_id: id }, (ok, data, error) => {
            if (seq !== service._detailSeq)
                return
            service.loading = false
            if (!ok) {
                service.lastError = error || "ra_game_failed"
                return
            }
            service.lastError = ""
            const normalized = service._normalizeGameDetail(data, summary)
            const nextCache = Object.assign({}, service._gameDetailsCache)
            nextCache[String(id)] = normalized
            service._gameDetailsCache = nextCache
            if (service.selectedGameId === id) {
                service.selectedGame = normalized.game
                service.achievements = normalized.achievements
                if (service.pinnedAchievement && Number(service.pinnedAchievement.gameId ?? 0) === id) {
                    const updated = normalized.achievements.find(a => a.key === service.pinnedAchievement.key)
                    if (updated) {
                        const refreshedPin = Object.assign({}, service.pinnedAchievement, {
                            unlocked: updated.unlocked,
                            icon: updated.icon,
                            earned: normalized.game.earned,
                            total: normalized.game.total
                        })
                        service.pinnedAchievement = refreshedPin
                        service._savePinned(refreshedPin)
                    }
                }
            }
        })
    }

    function _toUrl(pathOrUrl) {
        const value = String(pathOrUrl ?? "").trim()
        if (value === "")
            return ""
        if (value.indexOf("://") !== -1)
            return value
        return "file://" + value
    }

    function _cacheBadge(key, url) {
        if (key === "" || url === "")
            return url
        if (_badgeCache[key] !== url) {
            const next = Object.assign({}, _badgeCache)
            next[key] = url
            _badgeCache = next
        }
        return url
    }

    function _normalizeGames(data) {
        const list = Array.isArray(data?.Results) ? data.Results : (Array.isArray(data) ? data : [])
        const result = []
        for (let i = 0; i < list.length; i++) {
            const raw = list[i]
            if (!raw || typeof raw !== "object")
                continue
            const id = Number(raw.GameID ?? raw.id ?? 0)
            if (id <= 0)
                continue
            const total = Number(raw.MaxPossible ?? raw.NumAchievements ?? 0)
            const earned = Number(raw.NumAwardedHardcore ?? raw.NumAwarded ?? 0)
            const percent = total > 0 ? Math.round((earned / total) * 100) : 0
            result.push({
                gameId: id,
                title: String(raw.Title ?? ""),
                consoleName: String(raw.ConsoleName ?? ""),
                cover: _toUrl(raw.image_box_art_local || raw.image_icon_local || raw.ImageIcon || ""),
                total: total,
                earned: earned,
                completionPercent: percent
            })
        }
        return result
    }

    function _normalizeGameDetail(data, fallbackSummary) {
        const raw = data && typeof data === "object" ? data : {}
        const id = Number(raw.ID ?? fallbackSummary?.gameId ?? 0)
        const total = Number(raw.NumAchievements ?? fallbackSummary?.total ?? 0)
        const earned = Number(raw.NumAwardedToUserHardcore ?? raw.NumAwardedToUser ?? fallbackSummary?.earned ?? 0)
        const percent = total > 0 ? Math.round((earned / total) * 100) : 0
        const cover = _toUrl(
            raw.image_box_art_local
            || raw.image_title_local
            || raw.image_icon_local
            || raw.ImageBoxArt
            || raw.ImageIcon
            || fallbackSummary?.cover
            || ""
        )
        const game = {
            gameId: id,
            title: String(raw.Title ?? fallbackSummary?.title ?? ""),
            consoleName: String(raw.ConsoleName ?? fallbackSummary?.consoleName ?? ""),
            cover: cover,
            total: total,
            earned: earned,
            completionPercent: percent
        }

        const rawList = Array.isArray(raw.Achievements) ? raw.Achievements : []
        const list = []
        for (let i = 0; i < rawList.length; i++) {
            const item = rawList[i]
            if (!item || typeof item !== "object")
                continue
            const achId = Number(item.ID ?? item.id ?? 0)
            const earnedDate = String(item.DateEarned ?? "")
            const hardcoreDate = String(item.DateEarnedHardcore ?? "")
            const unlocked = earnedDate !== "" || hardcoreDate !== ""
            const badgeName = String(item.BadgeName ?? achId)
            const unlockedUrl = _toUrl(item.badge_unlocked_path || item.BadgeURL || "")
            const lockedUrl = _toUrl(item.badge_locked_path || item.badge_unlocked_path || item.BadgeURL || "")
            const iconUrl = _cacheBadge(badgeName + (unlocked ? ":u" : ":l"), unlocked ? unlockedUrl : lockedUrl)
            list.push({
                key: String(achId > 0 ? achId : i),
                id: achId,
                title: String(item.Title ?? ""),
                description: String(item.Description ?? ""),
                points: Number(item.Points ?? 0),
                trueRatio: Number(item.TrueRatio ?? 0),
                type: String(item.Type ?? ""),
                unlocked: unlocked,
                hardcore: hardcoreDate !== "",
                earnedDate: hardcoreDate !== "" ? hardcoreDate : earnedDate,
                icon: iconUrl,
                unlockedIcon: unlockedUrl,
                displayOrder: Number(item.DisplayOrder ?? i)
            })
        }
        list.sort((a, b) => a.displayOrder - b.displayOrder)
        return { game: game, achievements: list }
    }
}

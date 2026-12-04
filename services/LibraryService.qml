import QtQuick

// Library & game session model for the Library screen.
// Bridges dconsole library.* and session.* IPC via DconsoleBridge and maintains
// a ListModel updated in place (diffing by gameId) so ListView delegates are
// never destroyed on live refreshes or favorite/session updates.
Item {
    id: service
    visible: false

    property var bridge: null
    property bool live: false
    readonly property bool connected: bridge ? bridge.connected : false

    property string activeFilter: "installed" // "installed" | "recent" | "favorites" | "all"
    property int limit: 100
    property int offset: 0

    property bool loading: false
    property bool syncing: false
    property bool launching: false
    property int launchingGameId: 0
    property var activeSession: null
    property int activeSessionGameId: 0
    property var currentDetail: null
    property bool detailLoading: false
    property string lastError: ""

    readonly property alias gamesModel: _gamesModel
    readonly property int count: _gamesModel.count

    property int _refreshSeq: 0
    property int _detailSeq: 0

    signal launchSucceeded(int gameId)
    signal launchFailed(string error)
    signal synced(var summary)

    ListModel {
        id: _gamesModel
    }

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

    Connections {
        target: service.bridge
        ignoreUnknownSignals: true

        function onEvent(topic, data) {
            if (topic === "library.synced") {
                service.syncing = false
                service.synced(data)
                if (service.live)
                    service.refresh()
            } else if (topic === "session.starting") {
                service.launching = true
                const gid = Number(data?.game_id ?? service.launchingGameId)
                if (gid > 0)
                    service.launchingGameId = gid
            } else if (topic === "session.started") {
                service.launching = false
                service.launchingGameId = 0
                service.activeSession = data ?? null
                service.activeSessionGameId = Number(data?.game_id ?? 0)
                service.launchSucceeded(service.activeSessionGameId)
            } else if (topic === "session.failed") {
                service.launching = false
                service.launchingGameId = 0
                const msg = String(data?.error ?? data?.message ?? "session_failed")
                service.lastError = msg
                service.launchFailed(msg)
            } else if (topic === "session.ended") {
                service.activeSession = null
                service.activeSessionGameId = 0
                if (service.live)
                    service.refresh()
            }
        }
    }

    function _normalizeRow(raw) {
        if (!raw || typeof raw !== "object")
            return null
        const gid = Number(raw.id ?? raw.game_id ?? 0)
        if (!gid || isNaN(gid))
            return null
        return {
            gameId: gid,
            title: String(raw.title ?? raw.name ?? ""),
            source: String(raw.source ?? ""),
            platform: String(raw.platform ?? ""),
            coverPath: String(raw.cover_path ?? ""),
            heroPath: String(raw.hero_path ?? ""),
            isInstalled: Boolean(raw.is_installed ?? false),
            isFavorite: Boolean(raw.is_favorite ?? raw.favorite ?? false),
            playtimeSec: Number(raw.playtime_sec ?? raw.playtime_seconds ?? 0),
            lastPlayedAt: String(raw.last_played_at ?? ""),
            launchUri: String(raw.launch_uri ?? "")
        }
    }

    function _extractList(data) {
        const rawList = Array.isArray(data)
            ? data
            : (Array.isArray(data?.games) ? data.games : (Array.isArray(data?.items) ? data.items : []))
        const out = []
        for (let i = 0; i < rawList.length; i++) {
            const row = _normalizeRow(rawList[i])
            if (row)
                out.push(row)
        }
        return out
    }

    function _updateRowInPlace(index, row) {
        const existing = _gamesModel.get(index)
        for (const key in row) {
            if (existing[key] !== row[key])
                _gamesModel.setProperty(index, key, row[key])
        }
    }

    function _syncGamesModel(data) {
        const next = _extractList(data)
        const desiredIds = {}
        for (let i = 0; i < next.length; i++)
            desiredIds[next[i].gameId] = true

        // 1. Remove rows no longer present
        for (let i = _gamesModel.count - 1; i >= 0; i--) {
            if (!desiredIds[_gamesModel.get(i).gameId])
                _gamesModel.remove(i, 1)
        }

        // 2. Reconcile order and update properties in place
        for (let i = 0; i < next.length; i++) {
            const row = next[i]
            let foundIdx = -1
            for (let j = i; j < _gamesModel.count; j++) {
                if (_gamesModel.get(j).gameId === row.gameId) {
                    foundIdx = j
                    break
                }
            }
            if (foundIdx === -1) {
                _gamesModel.insert(i, row)
            } else {
                if (foundIdx !== i)
                    _gamesModel.move(foundIdx, i, 1)
                _updateRowInPlace(i, row)
            }
        }
    }

    function _findIndexById(gameId) {
        const target = Number(gameId)
        for (let i = 0; i < _gamesModel.count; i++) {
            if (_gamesModel.get(i).gameId === target)
                return i
        }
        return -1
    }

    function _filterParams() {
        const params = { limit: service.limit, offset: service.offset }
        switch (service.activeFilter) {
        case "recent":
            params.preset = "recent"
            params.sort = "last_played"
            break
        case "installed":
            params.installed_only = true
            params.sort = "title"
            break
        case "favorites":
            params.favorites_only = true
            params.sort = "title"
            break
        default:
            params.sort = "title"
            break
        }
        return params
    }

    function setFilter(filterId) {
        const normalized = String(filterId || "recent")
        if (service.activeFilter === normalized)
            return
        service.activeFilter = normalized
        refresh()
    }

    function refresh() {
        if (!connected) {
            lastError = "dconsole_unavailable"
            return
        }
        const seq = ++service._refreshSeq
        service.loading = true
        bridge.sendCommand("library.list", _filterParams(), (ok, data, error) => {
            if (seq !== service._refreshSeq)
                return
            service.loading = false
            if (!ok) {
                service.lastError = error || "library_unavailable"
                return
            }
            service.lastError = ""
            service._syncGamesModel(data)
        })
        bridge.sendCommand("session.active", null, (ok, data) => {
            if (seq !== service._refreshSeq || !ok)
                return
            if (data && typeof data === "object" && Number(data.game_id ?? 0) > 0) {
                service.activeSession = data
                service.activeSessionGameId = Number(data.game_id)
            } else {
                service.activeSession = null
                service.activeSessionGameId = 0
            }
        })
    }

    function fetchDetail(gameId, callback) {
        const gid = Number(gameId)
        if (!connected || !gid) {
            if (callback)
                callback(false, null, "dconsole_unavailable")
            return
        }
        const seq = ++service._detailSeq
        service.detailLoading = true
        bridge.sendCommand("library.detail", { game_id: gid }, (ok, data, error) => {
            if (seq !== service._detailSeq)
                return
            service.detailLoading = false
            if (!ok) {
                service.lastError = error || "detail_unavailable"
                if (callback)
                    callback(false, null, service.lastError)
                return
            }
            service.lastError = ""
            service.currentDetail = data ?? null
            if (callback)
                callback(true, service.currentDetail, "")
        })
    }

    function sync(sources, callback) {
        if (!connected) {
            lastError = "dconsole_unavailable"
            if (callback)
                callback(false, null, lastError)
            return
        }
        service.syncing = true
        bridge.sendCommand("library.sync", { sources: Array.isArray(sources) ? sources : [] }, (ok, data, error) => {
            service.syncing = false
            if (!ok) {
                service.lastError = error || "sync_failed"
                if (callback)
                    callback(false, null, service.lastError)
                return
            }
            service.lastError = ""
            service.refresh()
            if (callback)
                callback(true, data, "")
        })
    }

    function setFavorite(gameId, favorite, callback) {
        const gid = Number(gameId)
        const nextFav = Boolean(favorite)
        if (!connected || !gid) {
            if (callback)
                callback(false, null, "dconsole_unavailable")
            return
        }
        const idx = _findIndexById(gid)
        const prevFav = idx >= 0 ? _gamesModel.get(idx).isFavorite : !nextFav
        if (idx >= 0)
            _gamesModel.setProperty(idx, "isFavorite", nextFav)

        bridge.sendCommand("library.favorite", { game_id: gid, favorite: nextFav }, (ok, data, error) => {
            if (!ok) {
                const rollbackIdx = _findIndexById(gid)
                if (rollbackIdx >= 0)
                    _gamesModel.setProperty(rollbackIdx, "isFavorite", prevFav)
                service.lastError = error || "favorite_failed"
                if (callback)
                    callback(false, null, service.lastError)
                return
            }
            service.lastError = ""
            if (service.activeFilter === "favorites" && !nextFav)
                service.refresh()
            if (callback)
                callback(true, data, "")
        })
    }

    function toggleFavorite(gameId, callback) {
        const idx = _findIndexById(gameId)
        if (idx < 0)
            return
        setFavorite(gameId, !_gamesModel.get(idx).isFavorite, callback)
    }

    function launch(gameId, gamepadProfileId, callback) {
        const gid = Number(gameId)
        if (!connected || !gid) {
            const err = "dconsole_unavailable"
            service.lastError = err
            service.launchFailed(err)
            if (callback)
                callback(false, null, err)
            return
        }
        service.launching = true
        service.launchingGameId = gid
        const params = { game_id: gid }
        if (gamepadProfileId !== undefined && gamepadProfileId !== null && String(gamepadProfileId) !== "")
            params.gamepad_profile_id = String(gamepadProfileId)

        bridge.sendCommand("library.launch", params, (ok, data, error) => {
            if (!ok) {
                service.launching = false
                service.launchingGameId = 0
                service.lastError = error || "launch_failed"
                service.launchFailed(service.lastError)
                if (callback)
                    callback(false, null, service.lastError)
                return
            }
            service.lastError = ""
            service.launchSucceeded(gid)
            if (callback)
                callback(true, data, "")
        })
    }
}

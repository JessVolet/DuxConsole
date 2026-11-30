import QtQuick

// Launcher data. library.home and quickplay.history are local queries, so the
// service refreshes them on demand and after daemon events instead of polling.
Item {
    id: service
    visible: false

    signal updated()
    signal launchSucceeded(int gameId)
    signal quickplaySucceeded(int index)

    property var bridge: null
    readonly property bool connected: bridge ? bridge.connected : false

    // Set by Home while its launcher is on screen; hidden work stays idle.
    property bool active: false

    property string phase: "idle"
    property bool ready: false
    property var home: ({})
    property var quickplay: ({})
    property string lastError: ""

    property bool _homeLoading: false
    property bool _historyLoading: false

    readonly property var continuePlaying: Array.isArray(home.continue_playing) ? home.continue_playing : []
    readonly property var mostPlayed: Array.isArray(home.most_played) ? home.most_played : []
    readonly property var favorites: Array.isArray(home.favorites) ? home.favorites : []
    readonly property var recentCaptures: Array.isArray(home.recent_captures) ? home.recent_captures : []
    readonly property var quickplayEntries: Array.isArray(quickplay.entries) ? quickplay.entries : []

    readonly property var heroGame: _first(continuePlaying) ?? _first(mostPlayed) ?? _first(favorites)
    readonly property int totalGames: Number(home?.stats?.total_games ?? 0)
    readonly property int totalPlaytimeSec: Number(home?.stats?.total_playtime_sec ?? 0)
    readonly property bool empty: ready && !heroGame && favorites.length === 0 && quickplayEntries.length === 0

    onActiveChanged: {
        if (active) {
            service.refresh()
            service.refreshQuickPlay()
        }
    }

    onConnectedChanged: {
        if (connected && service.active) {
            service.refresh()
            service.refreshQuickPlay()
        }
    }

    Connections {
        target: service.bridge
        ignoreUnknownSignals: true

        function onEvent(topic, data) {
            if (topic === "library.synced" || topic === "library.artwork_enriched" || topic === "session.ended") {
                if (service.active)
                    service.refresh()
            }
        }
    }

    function _first(list) {
        return Array.isArray(list) && list.length > 0 ? list[0] : null
    }

    function refresh(force) {
        if (!service.bridge || (!service.active && force !== true) || service._homeLoading)
            return
        service._homeLoading = true
        if (!service.ready)
            service.phase = "loading"
        service._command("library.home", { row_limit: 10, feed_limit: 4 }, (ok, data, error) => {
            service._homeLoading = false
            if (ok) {
                service.home = data && typeof data === "object" ? data : ({})
                service.ready = true
                service.phase = "ready"
                service.lastError = ""
                service.updated()
                return
            }
            service.phase = service.ready ? "ready" : "error"
            service.lastError = String(error ?? "library_unavailable")
        })
    }

    function refreshQuickPlay() {
        if (!service.bridge || !service.active || service._historyLoading)
            return
        service._historyLoading = true
        service._command("quickplay.history", {}, (ok, data) => {
            service._historyLoading = false
            // An unconfigured history is an empty shelf, not a library error.
            service.quickplay = ok && data && typeof data === "object" ? data : ({ entries: [] })
            service.updated()
        })
    }

    function launch(gameId, callback) {
        const id = Number(gameId)
        if (!Number.isFinite(id) || id <= 0) {
            if (callback)
                callback(false, undefined, "invalid_game")
            return
        }
        service._command("library.launch", { game_id: id }, (ok, data, error) => {
            if (ok)
                service.launchSucceeded(id)
            if (callback)
                callback(ok, data, error)
        })
    }

    function launchQuickPlay(index, callback) {
        const position = Number(index)
        if (!Number.isFinite(position) || position < 0) {
            if (callback)
                callback(false, undefined, "invalid_entry")
            return
        }
        service._command("quickplay.launch", { index: position }, (ok, data, error) => {
            if (ok)
                service.quickplaySucceeded(position)
            if (callback)
                callback(ok, data, error)
        })
    }

    function setFavorite(gameId, favorite, callback) {
        const id = Number(gameId)
        if (!Number.isFinite(id) || id <= 0) {
            if (callback)
                callback(false, undefined, "invalid_game")
            return
        }
        service._command("library.favorite", { game_id: id, favorite: favorite === true }, (ok, data, error) => {
            if (ok)
                service.refresh(true)
            if (callback)
                callback(ok, data, error)
        })
    }

    function _command(action, params, callback) {
        if (!service.bridge) {
            if (callback)
                callback(false, undefined, "dconsole_unavailable")
            return
        }
        service.bridge.sendCommand(action, params, (ok, data, error) => {
            if (!ok)
                service.lastError = String(error ?? "command_failed")
            if (callback)
                callback(ok, data, String(error ?? ""))
        })
    }
}

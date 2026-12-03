import QtQuick

// Capture/vault model for the Captures screen. dconsole is the only source:
// commands go through DconsoleBridge and vault.indexed triggers a debounced
// refresh so the gallery follows captures taken outside the overlay.
Item {
    id: service
    visible: false

    property var bridge: null
    property bool live: false
    property int limit: 50

    readonly property bool connected: bridge ? bridge.connected : false
    property var entries: []
    property var albums: []
    property bool recording: false
    property bool replayActive: false
    property string backend: ""
    property string lastError: ""
    property int _pendingActions: 0
    readonly property bool busy: _pendingActions > 0

    property int _refreshSeq: 0
    property var _gameArtworkCache: ({})
    property var _pendingGameIds: ({})
    property int artworkRevision: 0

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
            if (topic === "vault.indexed")
                refreshTimer.restart()
        }
    }

    Timer {
        id: refreshTimer
        interval: 150
        onTriggered: service.refresh()
    }

    function refresh() {
        if (!live)
            return
        if (!connected) {
            lastError = "dconsole_unavailable"
            return
        }
        const seq = ++service._refreshSeq
        bridge.sendCommand("vault.list", { limit: service.limit }, (ok, data, error) => {
            if (seq !== service._refreshSeq)
                return
            if (!ok) {
                service.lastError = error || "vault_unavailable"
                return
            }
            service.lastError = ""
            service.entries = service._normalizeList(data)
        })
        bridge.sendCommand("vault.albums", null, (ok, data) => {
            if (seq !== service._refreshSeq || !ok)
                return
            service.albums = service._normalizeAlbums(data)
        })
        refreshStatus()
    }

    function refreshStatus() {
        if (!live || !connected)
            return
        bridge.sendCommand("capture.status", null, (ok, data) => {
            if (!ok)
                return
            service._applyStatus(data)
        })
    }

    function takeScreenshot() {
        return _action("capture.screenshot")
    }

    function startRecording() {
        return _action("capture.start")
    }

    function stopRecording() {
        return _action("capture.stop")
    }

    function toggleRecording() {
        return recording ? stopRecording() : startRecording()
    }

    function saveReplay() {
        return _action("capture.replay")
    }

    function setFavorite(captureId, favorite) {
        return _action("vault.set_favorite", { capture_id: Number(captureId), favorite: Boolean(favorite) })
    }

    function setAlbum(captureId, album) {
        return _action("vault.set_album", { capture_id: Number(captureId), album: String(album ?? "") })
    }

    function deleteCapture(captureId) {
        return _action("vault.delete", { capture_id: Number(captureId) })
    }

    function syncVault() {
        return _action("vault.sync")
    }

    function gameArtwork(gameId) {
        const revision = artworkRevision
        const id = Number(gameId ?? 0)
        if (id <= 0 || revision < 0)
            return ""
        return _gameArtworkCache[String(id)] ?? ""
    }

    function fetchGameArtwork(gameId) {
        const id = Number(gameId ?? 0)
        if (id <= 0 || !connected)
            return
        const key = String(id)
        if (key in _gameArtworkCache || _pendingGameIds[key] === true)
            return
        _pendingGameIds[key] = true
        bridge.sendCommand("library.detail", { game_id: id }, (ok, data) => {
            delete service._pendingGameIds[key]
            if (!ok)
                return
            const game = data?.game ?? data
            const path = String(game?.cover_path ?? game?.hero_path ?? "")
            const next = Object.assign({}, service._gameArtworkCache)
            next[key] = path !== "" ? "file://" + path : ""
            service._gameArtworkCache = next
            service.artworkRevision += 1
        })
    }

    function _action(action, params) {
        if (!connected) {
            lastError = "dconsole_unavailable"
            return ""
        }
        service._pendingActions += 1
        return bridge.sendCommand(action, params, (ok, data, error) => {
            service._pendingActions = Math.max(0, service._pendingActions - 1)
            if (!ok) {
                service.lastError = error || "capture_failed"
                return
            }
            service.lastError = ""
            if (action === "capture.status")
                service._applyStatus(data)
            else if (action.indexOf("capture.") === 0) {
                if (action === "capture.start" || action === "capture.stop")
                    service.refreshStatus()
                service.refresh()
            } else {
                service.refresh()
            }
        })
    }

    function _applyStatus(data) {
        if (!data || typeof data !== "object")
            return
        recording = data.recording === true
        replayActive = data.replay_active === true
        backend = String(data.backend ?? "")
    }

    function _normalizeList(list) {
        const result = []
        if (!Array.isArray(list))
            return result
        for (let i = 0; i < list.length; i++) {
            const entry = _normalize(list[i])
            if (entry)
                result.push(entry)
        }
        return result
    }

    function _normalize(raw) {
        if (!raw || typeof raw !== "object")
            return null
        const id = Number(raw.id ?? 0)
        if (id <= 0)
            return null
        const kind = String(raw.kind ?? "screenshot") === "clip" ? "recording" : String(raw.kind ?? "screenshot")
        const isVideo = kind === "recording" || kind === "replay"
        const game = String(raw.game_title_snapshot ?? "")
        const gameId = Number(raw.game_id ?? 0)
        const fullPath = String(raw.path ?? "")
        const thumbPath = String(raw.thumb_path ?? "")
        const tilePath = thumbPath !== "" ? thumbPath : (kind === "screenshot" ? fullPath : "")
        const previewPath = (kind === "screenshot" && fullPath !== "")
            ? fullPath
            : (thumbPath !== "" ? thumbPath : fullPath)
        const cover = String(raw.cover_path ?? raw.game_artwork ?? "")
        if (gameId > 0 && cover !== "" && !(String(gameId) in _gameArtworkCache)) {
            const next = Object.assign({}, _gameArtworkCache)
            next[String(gameId)] = "file://" + cover
            _gameArtworkCache = next
        }
        return {
            key: String(id),
            id: id,
            gameId: gameId,
            kind: kind,
            isVideo: isVideo,
            title: game !== "" ? game : _fileTitle(raw.path),
            game: game,
            when: _whenLabel(Number(raw.created_at ?? 0)),
            album: String(raw.album ?? ""),
            favorite: raw.is_favorite === true,
            localExists: raw.local_exists !== false,
            remoteUrl: String(raw.remote_url ?? ""),
            artwork: tilePath !== "" ? "file://" + tilePath : "",
            previewArtwork: previewPath !== "" ? "file://" + previewPath : "",
            mediaUrl: (isVideo && fullPath !== "") ? "file://" + fullPath : "",
            duration: _durationLabel(Number(raw.duration_ms ?? 0)),
            createdAt: Number(raw.created_at ?? 0)
        }
    }

    function _normalizeAlbums(list) {
        const result = []
        if (!Array.isArray(list))
            return result
        for (let i = 0; i < list.length; i++) {
            const raw = list[i]
            if (!raw || typeof raw !== "object")
                continue
            const name = String(raw.album ?? "")
            if (name === "")
                continue
            result.push({ name: name, count: Number(raw.count ?? 0) })
        }
        return result
    }

    function _fileTitle(path) {
        const file = String(path ?? "").split("/").pop() ?? ""
        return file.replace(/\.[^.]+$/, "")
    }

    function _whenLabel(createdAt) {
        if (createdAt <= 0)
            return ""
        const date = new Date(createdAt * 1000)
        const now = new Date()
        if (date.toDateString() === now.toDateString())
            return Qt.formatTime(date, "HH:mm")
        return Qt.formatDate(date, "dd/MM")
    }

    function _durationLabel(durationMs) {
        const total = Math.round(durationMs / 1000)
        if (total <= 0)
            return ""
        const minutes = Math.floor(total / 60)
        const seconds = total % 60
        return minutes + ":" + (seconds < 10 ? "0" : "") + seconds
    }
}

import QtQuick
import QtTest
import "../../services"

TestCase {
    id: test
    name: "LibraryService"

    QtObject {
        id: fakeBridge
        property bool connected: false
        property int nextId: 1
        property var calls: []
        property var callbacks: ({})

        signal event(string topic, var data)

        function sendCommand(action, params, callback) {
            const id = "q" + nextId++
            calls.push({ id: id, action: action, params: params })
            callbacks[id] = callback
            return id
        }

        function respond(action, ok, data, error) {
            for (let i = 0; i < calls.length; ++i) {
                const call = calls[i]
                if (call.action !== action)
                    continue
                const callback = callbacks[call.id]
                if (!callback)
                    continue
                delete callbacks[call.id]
                callback(ok, data, error)
                return true
            }
            return false
        }
    }

    LibraryService {
        id: library
        bridge: fakeBridge
    }

    SignalSpy {
        id: launchSpy
        target: library
        signalName: "launchSucceeded"
    }

    function homePayload() {
        return {
            continue_playing: [
                { id: 1, title: "Game A", platform: "steam", cover_path: "/tmp/a.jpg", playtime_sec: 3600 }
            ],
            most_played: [],
            favorites: [
                { id: 2, title: "Game B", platform: "emu" }
            ],
            stats: { total_games: 12, total_playtime_sec: 7200 },
            recent_captures: []
        }
    }

    function quickplayPayload() {
        return {
            entries: [
                { path: "/roms/a.zip", label: "Retro A", launchable: true, resumable: true }
            ]
        }
    }

    function init() {
        fakeBridge.connected = false
        fakeBridge.calls = []
        fakeBridge.callbacks = ({})
        library.active = false
        library.home = ({})
        library.quickplay = ({})
        library.ready = false
        library.phase = "idle"
        library.lastError = ""
        library._homeLoading = false
        library._historyLoading = false
        launchSpy.clear()
    }

    function test_hiddenLauncherDoesNotQuery() {
        library.refresh()

        compare(fakeBridge.calls.length, 0)
    }

    function test_activationLoadsHomeAndQuickPlay() {
        library.active = true

        compare(fakeBridge.calls.length, 2)
        compare(fakeBridge.calls[0].action, "library.home")
        compare(fakeBridge.calls[1].action, "quickplay.history")

        fakeBridge.respond("library.home", true, homePayload(), "")
        fakeBridge.respond("quickplay.history", true, quickplayPayload(), "")

        compare(library.ready, true)
        compare(library.phase, "ready")
        compare(library.heroGame.title, "Game A")
        compare(library.totalGames, 12)
        compare(library.totalPlaytimeSec, 7200)
        compare(library.quickplayEntries.length, 1)
        compare(library.empty, false)
    }

    function test_errorWithoutPreviousData() {
        library.active = true
        fakeBridge.respond("library.home", false, undefined, "timeout")
        fakeBridge.respond("quickplay.history", false, undefined, "timeout")

        compare(library.phase, "error")
        compare(library.lastError, "timeout")
        compare(library.ready, false)
        compare(library.quickplayEntries.length, 0)
    }

    function test_emptySnapshotIsReported() {
        library.active = true
        fakeBridge.respond("library.home", true, {
            continue_playing: [],
            most_played: [],
            favorites: [],
            stats: { total_games: 0, total_playtime_sec: 0 }
        }, "")
        fakeBridge.respond("quickplay.history", true, { entries: [] }, "")

        compare(library.ready, true)
        compare(library.heroGame, null)
        compare(library.empty, true)
    }

    function test_launchSendsGameIdAndSignals() {
        let result = null
        library.launch(42, (ok, data, error) => result = { ok: ok, error: error })

        compare(fakeBridge.calls[0].action, "library.launch")
        compare(fakeBridge.calls[0].params.game_id, 42)

        fakeBridge.respond("library.launch", true, undefined, "")

        compare(result.ok, true)
        compare(launchSpy.count, 1)
        compare(launchSpy.signalArguments[0][0], 42)
    }

    function test_invalidGameIdDoesNotReachDaemon() {
        let result = null
        library.launch(0, (ok, data, error) => result = { ok: ok, error: error })

        compare(fakeBridge.calls.length, 0)
        compare(result.ok, false)
        compare(result.error, "invalid_game")
    }

    function test_quickplayLaunchSendsIndex() {
        library.launchQuickPlay(3)

        compare(fakeBridge.calls[0].action, "quickplay.launch")
        compare(fakeBridge.calls[0].params.index, 3)
    }

    function test_syncEventOnlyRefreshesWhileActive() {
        fakeBridge.event("library.synced", { upserted: 1 })
        compare(fakeBridge.calls.length, 0)

        library.active = true
        fakeBridge.calls = []
        fakeBridge.callbacks = ({})
        library._homeLoading = false
        library._historyLoading = false

        fakeBridge.event("library.synced", { upserted: 1 })
        compare(fakeBridge.calls.length, 1)
        compare(fakeBridge.calls[0].action, "library.home")
    }

    function test_favoriteSendsFlagAndRefreshes() {
        library.setFavorite(7, true)

        compare(fakeBridge.calls[0].action, "library.favorite")
        compare(fakeBridge.calls[0].params.game_id, 7)
        compare(fakeBridge.calls[0].params.favorite, true)

        fakeBridge.respond("library.favorite", true, undefined, "")

        compare(fakeBridge.calls.length, 2)
        compare(fakeBridge.calls[1].action, "library.home")
    }
}

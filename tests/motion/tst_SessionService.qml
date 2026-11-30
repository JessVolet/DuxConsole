import QtQuick
import QtTest
import "../../services"

TestCase {
    id: test
    name: "SessionService"

    QtObject {
        id: fakeBridge
        property bool connected: false
        property var sent: []
        property var lastCallback: null

        signal event(string topic, var data)

        function sendCommand(action, params, callback) {
            sent.push({ action: action, params: params })
            lastCallback = callback
            return "q-test"
        }

        function respond(ok, data, error) {
            const callback = lastCallback
            lastCallback = null
            if (callback)
                callback(ok, data, error)
        }
    }

    SessionService {
        id: session
        bridge: fakeBridge
    }

    SignalSpy {
        id: endedSpy
        target: session
        signalName: "sessionEnded"
    }

    function init() {
        fakeBridge.connected = false
        fakeBridge.sent = []
        fakeBridge.lastCallback = null
        session._reset()
        endedSpy.clear()
    }

    function test_refreshLoadsIdleStatus() {
        fakeBridge.connected = true
        fakeBridge.sent = []
        fakeBridge.lastCallback = null

        session.refresh()

        compare(fakeBridge.sent[0].action, "session.active")
        fakeBridge.respond(true, { state: "idle", active: false, session: null }, "")

        compare(session.available, true)
        compare(session.active, false)
        compare(session.phase, "idle")
        compare(session.session, null)
    }

    function test_startingStatusKeepsPendingGame() {
        fakeBridge.event("session.starting", {
            state: "starting",
            active: false,
            session: null,
            pending: { game_id: 7, title: "Soon", source: "steam", external_id: "7" }
        })

        compare(session.available, true)
        compare(session.active, false)
        compare(session.phase, "starting")
        compare(session.pending.game_id, 7)
        compare(session.pending.title, "Soon")
    }

    function test_failedStatusCarriesError() {
        fakeBridge.event("session.failed", { state: "failed", active: false, error: "launch failed" })

        compare(session.phase, "failed")
        compare(session.lastError, "launch failed")
    }

    function test_startedEventActivatesSession() {
        fakeBridge.event("session.started", {
            session_id: 3,
            game_id: 42,
            title: "Game",
            source: "steam",
            external_id: "42",
            pid: 900,
            started_at: 100,
            duration_sec: 0
        })

        compare(session.available, true)
        compare(session.active, true)
        compare(session.phase, "running")
        compare(session.session.title, "Game")
        compare(session.session.game_id, 42)
        compare(session.pending, null)
    }

    function test_endedEventClearsSessionOnce() {
        fakeBridge.event("session.started", { session_id: 3, game_id: 42, title: "Game" })
        fakeBridge.event("session.ended", { session_id: 3, game_id: 42, title: "Game" })

        compare(session.active, false)
        compare(session.phase, "idle")
        compare(session.session, null)
        compare(endedSpy.count, 1)
    }

    function test_stopSendsSessionStop() {
        session.stop()

        compare(fakeBridge.sent[0].action, "session.stop")
    }

    function test_disconnectResetsAvailability() {
        fakeBridge.connected = true
        fakeBridge.respond(true, { state: "running", active: true, session: { game_id: 42 } }, "")

        fakeBridge.connected = false

        compare(session.available, false)
        compare(session.active, false)
        compare(session.session, null)
    }
}

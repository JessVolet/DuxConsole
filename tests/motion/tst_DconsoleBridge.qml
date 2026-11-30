import QtQuick
import QtTest
import "../../services"

TestCase {
    id: test
    name: "DconsoleBridge"

    QtObject {
        id: fakeInput
        property var presses: []
        property var releases: []
        property var analog: []
        property int resets: 0
        property var config: ({ analog: { right: { action: "I.Stick.R" } } })

        function handleRawPress(source, code, device) {
            presses.push({ source: source, code: code, device: device })
        }
        function handleRawRelease(source, code) {
            releases.push({ source: source, code: code })
        }
        function handleAnalog(action, x, y, device) {
            analog.push({ action: action, x: x, y: y, device: device })
        }
        function resetState() {
            resets += 1
        }
    }

    DconsoleBridge {
        id: bridge
        inputManager: fakeInput
    }

    SignalSpy {
        id: eventSpy
        target: bridge
        signalName: "event"
    }

    function init() {
        bridge.overlayActive = false
        bridge._pending = ({})
        bridge._versioned = false
        fakeInput.presses = []
        fakeInput.releases = []
        fakeInput.analog = []
        fakeInput.resets = 0
        eventSpy.clear()
    }

    function test_buildsVersionedEnvelope() {
        const message = bridge._buildCommand("library.list", "q7", { limit: 5, action: "ignored" })

        compare(message.v, 1)
        compare(message.id, "q7")
        compare(message.type, "command")
        compare(message.action, "library.list")
        compare(message.limit, 5)
    }

    function test_responseResolvesPendingById() {
        let result = null
        bridge._pending = {
            q1: { action: "status", callback: (ok, data, error) => result = { ok: ok, data: data, error: error }, deadline: Date.now() + 5000 }
        }

        bridge._handleMessage({ v: 1, type: "response", id: "q1", ok: true, data: { active: true } })

        compare(result.ok, true)
        compare(result.data.active, true)
        compare(bridge.pendingCount(), 0)
        compare(bridge.versioned, true)
    }

    function test_errorResponseCarriesErrorText() {
        let result = null
        bridge._pending = {
            q2: { action: "window.focus", callback: (ok, data, error) => result = { ok: ok, error: error }, deadline: Date.now() + 5000 }
        }

        bridge._handleMessage({ v: 1, type: "response", id: "q2", ok: false, error: "missing window_id" })

        compare(result.ok, false)
        compare(result.error, "missing window_id")
    }

    function test_eventIsRepublishedByTopic() {
        bridge._handleMessage({
            v: 1,
            type: "event",
            topic: "controller.telemetry",
            data: { capacity: 44, status: "Discharging", present: true }
        })

        compare(eventSpy.count, 1)
        compare(eventSpy.signalArguments[0][0], "controller.telemetry")
        compare(eventSpy.signalArguments[0][1].capacity, 44)
    }

    function test_controllerInputReachesInputManager() {
        bridge.overlayActive = true

        bridge._handleMessage({
            v: 1,
            type: "event",
            topic: "controller.input",
            data: { type: "button", code: "BTN_SOUTH", pressed: true, device: "xbox" }
        })
        bridge._handleMessage({
            v: 1,
            type: "event",
            topic: "controller.input",
            data: { type: "axis", stick: "right", x: 0, y: -1, device: "xbox" }
        })

        compare(fakeInput.presses.length, 1)
        compare(fakeInput.presses[0].code, "BTN_SOUTH")
        compare(fakeInput.analog.length, 1)
        compare(fakeInput.analog[0].action, "I.Stick.R")
    }

    function test_inputIsIgnoredWhileOverlayClosed() {
        bridge._handleMessage({
            v: 1,
            type: "event",
            topic: "controller.input",
            data: { type: "button", code: "BTN_SOUTH", pressed: true, device: "xbox" }
        })

        compare(fakeInput.presses.length, 0)
    }

    function test_legacyButtonStillDispatches() {
        bridge.overlayActive = true

        bridge._handleMessage({ type: "button", code: "BTN_EAST", pressed: true, device: "playstation" })

        compare(fakeInput.presses.length, 1)
        compare(fakeInput.presses[0].code, "BTN_EAST")
        compare(eventSpy.count, 1)
        compare(eventSpy.signalArguments[0][0], "controller.input")
    }

    function test_legacyStatusResetsInput() {
        bridge._handleMessage({ type: "status", connected: true, grabbed: false })

        compare(fakeInput.resets, 1)
        compare(bridge.versioned, false)
    }

    function test_legacyAckResolvesMatchingAction() {
        let result = null
        bridge._pending = {
            q3: { action: "release", callback: (ok, data, error) => result = { ok: ok, error: error }, deadline: Date.now() + 5000 }
        }

        bridge._handleMessage({ type: "ack", action: "release", ok: true })

        compare(result.ok, true)
        compare(bridge.pendingCount(), 0)
    }

    function test_timeoutFailsPendingRequest() {
        let result = null
        bridge._pending = {
            q4: { action: "status", callback: (ok, data, error) => result = { ok: ok, error: error }, deadline: 1000 }
        }

        bridge._expirePending(2000)

        compare(result.ok, false)
        compare(result.error, "timeout")
        compare(bridge.pendingCount(), 0)
    }

    function test_sendCommandTracksPendingUntilResolved() {
        let result = null
        bridge.sendCommand("status", {}, (ok, data, error) => result = { ok: ok, error: error })

        compare(bridge.pendingCount(), 1)
        const id = Object.keys(bridge._pending)[0]
        compare(bridge._pending[id].action, "status")

        bridge._failPending("dconsole_unavailable")

        compare(bridge.pendingCount(), 0)
        compare(result.ok, false)
        compare(result.error, "dconsole_unavailable")
    }
}

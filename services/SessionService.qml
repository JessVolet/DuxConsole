import QtQuick

// Tracked game session state. dconsole owns the process; Home uses this service
// to decide between the game view and the launcher.
Item {
    id: service
    visible: false

    signal updated()
    signal sessionEnded()

    property var bridge: null
    readonly property bool connected: bridge ? bridge.connected : false

    // True after the first successful session.active response, so the UI can
    // fall back to the previous game view when dconsole is absent.
    property bool available: false
    property string phase: "idle"
    property bool active: false
    property var session: null
    property var pending: null
    property string lastError: ""

    onConnectedChanged: {
        if (connected)
            service.refresh()
        else
            service._reset()
    }

    Connections {
        target: service.bridge
        ignoreUnknownSignals: true

        function onEvent(topic, data) {
            if (topic === "session.starting" || topic === "session.failed")
                service._applyStatus(data)
            else if (topic === "session.started")
                service._applyStarted(data)
            else if (topic === "session.ended")
                service._applyEnded()
        }
    }

    function _reset() {
        service.available = false
        service.phase = "idle"
        service.active = false
        service.session = null
        service.pending = null
        service.lastError = ""
        service.updated()
    }

    function _applyStatus(data) {
        if (!data || typeof data !== "object")
            return
        service.available = true
        service.phase = String(data.state ?? "idle")
        service.active = data.active === true
        service.session = data.session && typeof data.session === "object" ? data.session : null
        service.pending = data.pending && typeof data.pending === "object" ? data.pending : null
        service.lastError = String(data.error ?? "")
        service.updated()
    }

    function _applyStarted(data) {
        if (!data || typeof data !== "object")
            return
        service.available = true
        service.active = true
        service.phase = "running"
        service.session = data
        service.pending = null
        service.lastError = ""
        service.updated()
    }

    function _applyEnded() {
        const wasActive = service.active
        service.available = true
        service.active = false
        service.phase = "idle"
        service.session = null
        service.pending = null
        service.updated()
        if (wasActive)
            service.sessionEnded()
    }

    function refresh(callback) {
        service._command("session.active", {}, (ok, data, error) => {
            if (ok)
                service._applyStatus(data)
            if (callback)
                callback(ok, data, error)
        })
    }

    function stop(callback) {
        service._command("session.stop", {}, callback)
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

import QtQuick
import Quickshell
import Quickshell.Io

// Single client for the dconsole socket. Services must not open their own:
// commands are correlated by id and pushes are republished by topic.
Item {
    id: bridge
    visible: false

    signal event(string topic, var data)
    signal response(string action, bool ok, var data, string error)
    signal legacyEvent(var message)
    signal protocolDetected(bool versioned)

    property var inputManager: null
    property bool overlayActive: false
    readonly property bool connected: socket.connected
    // False until the daemon answers with a versioned envelope; lets the
    // services keep working against the legacy-only daemon.
    readonly property bool versioned: _versioned
    property string lastError: ""

    property bool _versioned: false
    property var _pending: ({})
    property int _nextId: 1
    property int _overlaySeq: 0

    readonly property int _defaultTimeoutMs: 15000
    readonly property int _slowTimeoutMs: 180000
    readonly property var _slowActions: ["library.sync", "steam.sync", "ra.match_roms", "library.enrich_artwork"]

    function _timeoutFor(action) {
        return _slowActions.indexOf(action) !== -1 ? _slowTimeoutMs : _defaultTimeoutMs
    }

    function _buildCommand(action, id, params) {
        const message = { v: 1, id: id, type: "command", action: action }
        if (params) {
            for (const key in params) {
                if (key === "v" || key === "id" || key === "type" || key === "action")
                    continue
                message[key] = params[key]
            }
        }
        return message
    }

    // Returns the request id so callers can correlate logs or cancel later.
    function sendCommand(action, params, callback) {
        if (!action)
            return ""
        const id = "q" + bridge._nextId++
        bridge.lastError = ""
        if (!socket.connected) {
            if (callback)
                callback(false, undefined, "dconsole_unavailable")
            return id
        }
        if (callback) {
            bridge._pending[id] = {
                action: action,
                callback: callback,
                deadline: Date.now() + bridge._timeoutFor(action)
            }
            if (!watchdog.running)
                watchdog.start()
        }
        socket.write(JSON.stringify(bridge._buildCommand(action, id, params)) + "\n")
        return id
    }

    function _sendOverlayState() {
        if (!socket.connected)
            return
        // Versioned id with the legacy type: both daemons understand it and the
        // daemon owns the grab state, so the reply is informational only.
        bridge._overlaySeq += 1
        socket.write(JSON.stringify({
            v: 1,
            id: "overlay-" + bridge._overlaySeq,
            type: "overlay",
            active: bridge.overlayActive
        }) + "\n")
    }

    onOverlayActiveChanged: _sendOverlayState()

    onConnectedChanged: {
        if (connected) {
            bridge.lastError = ""
            bridge._sendOverlayState()
        } else {
            bridge.inputManager?.resetState()
            bridge._failPending("dconsole_unavailable")
        }
    }

    function _handleLine(line) {
        const text = String(line ?? "").trim()
        if (text === "")
            return
        let message
        try {
            message = JSON.parse(text)
        } catch (_) {
            return
        }
        bridge._handleMessage(message)
    }

    function _handleMessage(message) {
        if (!message || typeof message !== "object")
            return

        if (message.type === "response") {
            bridge._markVersioned(true)
            const id = String(message.id ?? "")
            const pending = bridge._pending[id]
            const ok = message.ok === true
            const data = message.data
            const error = String(message.error ?? "")
            bridge._resolve(id, ok, data, error)
            bridge.response(pending ? pending.action : "", ok, data, error)
            return
        }

        if (message.type === "event") {
            bridge._markVersioned(true)
            bridge._emitEvent(String(message.topic ?? ""), message.data)
            return
        }

        if (message.type === "ack") {
            bridge._resolveLegacyAck(String(message.action ?? ""), message.ok === true, message.data, String(message.error ?? ""))
            return
        }

        if (message.type === "button" || message.type === "axis" || message.type === "status") {
            bridge._emitEvent(message.type === "status" ? "controller.status" : "controller.input", message)
            bridge.legacyEvent(message)
            return
        }

        bridge.legacyEvent(message)
    }

    function _emitEvent(topic, data) {
        if (topic === "controller.input")
            bridge._dispatchInput(data)
        else if (topic === "controller.status")
            bridge._applyControllerStatus(data)
        bridge.event(topic, data)
    }

    function _dispatchInput(data) {
        if (!data || typeof data !== "object")
            return
        if (!bridge.inputManager || !bridge.overlayActive)
            return

        if (data.type === "axis" && typeof data.stick === "string") {
            const action = bridge.inputManager.config?.analog?.[data.stick]?.action
            if (action)
                bridge.inputManager.handleAnalog(action, data.x, data.y, data.device)
        } else if (data.type === "button" && typeof data.code === "string") {
            if (data.pressed === true)
                bridge.inputManager.handleRawPress("gamepad", data.code, data.device)
            else if (data.pressed === false)
                bridge.inputManager.handleRawRelease("gamepad", data.code)
        }
    }

    function _applyControllerStatus(data) {
        // A released or refused grab must drop engagement so the next stick
        // write starts from neutral.
        if (!data || typeof data !== "object")
            return
        if (data.connected === false || data.grabbed === false)
            bridge.inputManager?.resetState()
    }

    function _markVersioned(value) {
        if (bridge._versioned === value)
            return
        bridge._versioned = value
        bridge.protocolDetected(value)
    }

    function _resolve(id, ok, data, error) {
        const pending = bridge._pending[id]
        if (!pending)
            return
        delete bridge._pending[id]
        if (Object.keys(bridge._pending).length === 0)
            watchdog.stop()
        if (pending.callback)
            pending.callback(ok, data, error)
    }

    function _resolveLegacyAck(action, ok, data, error) {
        const ids = Object.keys(bridge._pending)
        for (let i = 0; i < ids.length; i++) {
            const pending = bridge._pending[ids[i]]
            if (pending && pending.action === action) {
                bridge._resolve(ids[i], ok, data, error)
                return
            }
        }
    }

    function _expirePending(now) {
        const ids = Object.keys(bridge._pending)
        for (let i = 0; i < ids.length; i++) {
            const id = ids[i]
            const pending = bridge._pending[id]
            if (!pending || pending.deadline > now)
                continue
            bridge._resolve(id, false, undefined, "timeout")
        }
    }

    function _failPending(error) {
        const ids = Object.keys(bridge._pending)
        for (let i = 0; i < ids.length; i++)
            bridge._resolve(ids[i], false, undefined, error)
    }

    function pendingCount() {
        return Object.keys(bridge._pending).length
    }

    Timer {
        id: watchdog
        interval: 1000
        repeat: true
        onTriggered: bridge._expirePending(Date.now())
    }

    Socket {
        id: socket
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/dconsole.sock"
        connected: true

        parser: SplitParser {
            onRead: data => bridge._handleLine(data)
        }
    }

    Timer {
        id: reconnectTimer
        interval: 2000
        repeat: true
        running: !socket.connected
        onTriggered: socket.connected = true
    }
}

import QtQuick

// Window model for the overlay. dconsole's compositor adapter is the only
// source: this service never talks to Niri/Hyprland directly.
Item {
    id: wm
    visible: false

    property var bridge: null
    readonly property bool bridgeConnected: bridge ? bridge.connected : false

    property bool available: false
    property string status: "unavailable"
    property string backend: ""
    property string lastError: ""

    property var windows: []
    property var workspaces: []
    property var outputs: []

    readonly property var activeGameWindow: {
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].isActiveGame)
                return windows[i]
        }
        return null
    }

    onBridgeConnectedChanged: {
        if (bridgeConnected)
            wm.refresh()
        else
            wm._markUnavailable()
    }

    Connections {
        target: wm.bridge
        ignoreUnknownSignals: true

        function onEvent(topic, data) {
            if (topic === "compositor.windows_changed")
                wm.windows = wm._normalizeWindows(data)
            else if (topic === "compositor.workspaces_changed")
                wm.workspaces = wm._normalizeWorkspaces(data)
            else if (topic === "compositor.outputs_changed")
                wm.outputs = wm._normalizeOutputs(data)
            else
                return
            wm.available = true
            wm.status = "ready"
            wm.lastError = ""
        }
    }

    function _formatAppName(appId) {
        if (!appId || appId.length === 0)
            return ""
        const parts = String(appId).split(".")
        const base = parts[parts.length - 1]
        return base.charAt(0).toUpperCase() + base.slice(1)
    }

    function _normalizeWindow(raw) {
        if (!raw || typeof raw !== "object")
            return null
        return {
            id: String(raw.id ?? ""),
            pid: Number(raw.pid ?? -1),
            title: String(raw.title ?? ""),
            appId: String(raw.app_id ?? ""),
            appName: wm._formatAppName(raw.app_id),
            workspaceId: raw.workspace_id !== undefined && raw.workspace_id !== null ? String(raw.workspace_id) : "",
            workspaceIndex: Number(raw.workspace_index ?? -1),
            workspaceName: String(raw.workspace_name ?? ""),
            output: String(raw.output ?? ""),
            isFocused: raw.is_focused === true,
            isFloating: raw.is_floating === true,
            isFullscreen: raw.is_fullscreen === true,
            isActiveGame: raw.is_active_game === true,
            gameId: Number(raw.game_id ?? 0),
            region: String(raw.region ?? "")
        }
    }

    function _normalizeWindows(list) {
        const result = []
        if (!Array.isArray(list))
            return result
        for (let i = 0; i < list.length; i++) {
            const window = wm._normalizeWindow(list[i])
            if (window)
                result.push(window)
        }
        return result
    }

    function _normalizeWorkspaces(list) {
        const result = []
        if (!Array.isArray(list))
            return result
        for (let i = 0; i < list.length; i++) {
            const raw = list[i]
            if (!raw || typeof raw !== "object")
                continue
            result.push({
                id: String(raw.id ?? ""),
                index: Number(raw.index ?? raw.idx ?? -1),
                name: String(raw.name ?? ""),
                output: String(raw.output ?? ""),
                isActive: raw.is_active === true,
                isFocused: raw.is_focused === true
            })
        }
        return result
    }

    function _normalizeOutputs(list) {
        const result = []
        if (!Array.isArray(list))
            return result
        for (let i = 0; i < list.length; i++) {
            const raw = list[i]
            if (!raw || typeof raw !== "object")
                continue
            result.push({
                name: String(raw.name ?? ""),
                make: String(raw.make ?? ""),
                model: String(raw.model ?? ""),
                logicalWidth: Number(raw.logical_width ?? 0),
                logicalHeight: Number(raw.logical_height ?? 0),
                x: Number(raw.x ?? 0),
                y: Number(raw.y ?? 0),
                scale: Number(raw.scale ?? 1)
            })
        }
        return result
    }

    function _applyState(data) {
        if (!data || typeof data !== "object")
            return
        wm.backend = String(data.compositor ?? "")
        wm.windows = wm._normalizeWindows(data.windows)
        wm.workspaces = wm._normalizeWorkspaces(data.workspaces)
        wm.outputs = wm._normalizeOutputs(data.outputs)
        wm.available = wm.backend !== "" && wm.backend !== "noop"
        wm.status = wm.available ? "ready" : "unavailable"
        wm.lastError = wm.available ? "" : "compositor_backend_unavailable"
    }

    function _markUnavailable() {
        wm.available = false
        wm.status = "unavailable"
        wm.lastError = wm.bridge ? "compositor_unavailable" : "dconsole_unavailable"
        wm.windows = []
        wm.workspaces = []
        wm.outputs = []
    }

    function refresh(callback) {
        wm._command("compositor.state", {}, (ok, data, error) => {
            if (ok)
                wm._applyState(data)
            else
                wm._markUnavailable()
            if (callback)
                callback(ok, ok ? data : error)
        })
    }

    function _command(action, params, callback) {
        if (!wm.bridge) {
            if (callback)
                callback(false, "dconsole_unavailable")
            return
        }
        wm.bridge.sendCommand(action, params, (ok, data, error) => {
            const message = ok ? "" : String(error ?? "window_action_failed")
            wm.lastError = message
            if (callback)
                callback(ok, ok ? data : message)
        })
    }

    function windowById(windowId) {
        const target = String(windowId ?? "")
        if (target === "")
            return null
        for (let i = 0; i < windows.length; i++) {
            if (windows[i].id === target)
                return windows[i]
        }
        return null
    }

    function focusWindow(windowId, callback) {
        const window = windowById(windowId)
        if (!window) {
            if (callback)
                callback(false, "window_not_found")
            return
        }
        wm._command("window.focus", { window_id: window.id }, callback)
    }

    function moveWindowToMonitor(windowId, outputName, callback) {
        const window = windowById(windowId)
        if (!window) {
            if (callback)
                callback(false, "window_not_found")
            return
        }
        const name = String(outputName ?? "")
        if (!outputs.some(o => o.name === name)) {
            if (callback)
                callback(false, "monitor_unavailable")
            return
        }
        wm._command("window.move_to_monitor", { window_id: window.id, output: name }, callback)
    }

    function moveWindowToWorkspace(windowId, workspaceId, callback) {
        const window = windowById(windowId)
        if (!window) {
            if (callback)
                callback(false, "window_not_found")
            return
        }
        const target = String(workspaceId ?? "")
        const workspace = workspaces.find(w => w.id === target)
        if (!workspace) {
            if (callback)
                callback(false, "workspace_unavailable")
            return
        }
        wm._command("window.move_to_workspace", { window_id: window.id, workspace_id: workspace.id }, callback)
    }

    function toggleFullscreen(windowId, callback) {
        const window = windowById(windowId)
        if (!window) {
            if (callback)
                callback(false, "window_not_found")
            return
        }
        wm._command("window.toggle_fullscreen", { window_id: window.id }, callback)
    }

    function closeWindow(windowId, callback) {
        const window = windowById(windowId)
        if (!window) {
            if (callback)
                callback(false, "window_not_found")
            return
        }
        wm._command("window.close", { window_id: window.id }, callback)
    }
}

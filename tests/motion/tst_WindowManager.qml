import QtQuick
import QtTest
import "../../services"

TestCase {
    id: test
    name: "WindowManager"

    QtObject {
        id: fakeBridge
        property bool connected: false
        property var sent: []
        property var lastCallback: null
        property string lastAction: ""

        signal event(string topic, var data)

        function sendCommand(action, params, callback) {
            sent.push({ action: action, params: params })
            lastAction = action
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

    WindowManager {
        id: wm
        bridge: fakeBridge
    }

    function _state() {
        return {
            compositor: "niri",
            windows: [
                {
                    id: "0x10",
                    pid: 120,
                    title: "Editor",
                    app_id: "code",
                    workspace_id: "3",
                    workspace_index: 2,
                    workspace_name: "3",
                    output: "DP-1",
                    is_focused: true,
                    is_fullscreen: false,
                    is_floating: false,
                    is_active_game: false
                },
                {
                    id: "0x20",
                    pid: 900,
                    title: "Game",
                    app_id: "game",
                    workspace_id: "3",
                    workspace_index: 2,
                    workspace_name: "3",
                    output: "DP-1",
                    is_active_game: true,
                    game_id: 42
                }
            ],
            workspaces: [
                { id: "3", index: 2, name: "3", output: "DP-1", is_active: true, is_focused: true }
            ],
            outputs: [
                { name: "DP-1", make: "ACME", model: "Display", logical_width: 1920, logical_height: 1080 }
            ]
        }
    }

    function test_stateNormalizesStringIdsAndGameFlags() {
        wm._applyState(_state())

        compare(wm.available, true)
        compare(wm.backend, "niri")
        compare(wm.windows.length, 2)
        compare(wm.windows[0].id, "0x10")
        compare(typeof wm.windows[0].id, "string")
        compare(wm.windows[0].workspaceId, "3")
        compare(wm.windows[0].workspaceIndex, 2)
        compare(wm.windowById("0x20").title, "Game")
        compare(wm.activeGameWindow.gameId, 42)
        compare(wm.outputs[0].logicalWidth, 1920)
        compare(wm.workspaces[0].id, "3")
    }

    function test_noopBackendIsUnavailable() {
        wm._applyState({ compositor: "noop", windows: [], workspaces: [], outputs: [] })

        compare(wm.available, false)
        compare(wm.status, "unavailable")
        compare(wm.windows.length, 0)
    }

    function test_windowsEventReplacesCollection() {
        wm._applyState(_state())

        fakeBridge.event("compositor.windows_changed", [_state().windows[1]])

        compare(wm.windows.length, 1)
        compare(wm.windows[0].id, "0x20")
        compare(wm.status, "ready")
    }

    function test_focusSendsStringWindowId() {
        wm._applyState(_state())
        fakeBridge.connected = true
        fakeBridge.sent = []

        let result = null
        wm.focusWindow("0x10", (ok, error) => result = { ok: ok, error: error })

        compare(fakeBridge.sent.length, 1)
        compare(fakeBridge.sent[0].action, "window.focus")
        compare(fakeBridge.sent[0].params.window_id, "0x10")

        fakeBridge.respond(true, { accepted: true }, "")
        compare(result.ok, true)
        compare(wm.lastError, "")
    }

    function test_moveToWorkspaceRejectsUnknownTarget() {
        wm._applyState(_state())
        fakeBridge.connected = true
        fakeBridge.sent = []

        let result = null
        wm.moveWindowToWorkspace("0x10", "9", (ok, error) => result = { ok: ok, error: error })

        compare(fakeBridge.sent.length, 0)
        compare(result.ok, false)
        compare(result.error, "workspace_unavailable")
    }

    function test_backendErrorIsPropagated() {
        wm._applyState(_state())
        fakeBridge.connected = true
        fakeBridge.sent = []

        let result = null
        wm.closeWindow("0x20", (ok, error) => result = { ok: ok, error: error })
        fakeBridge.respond(false, undefined, "compositor backend unavailable")

        compare(result.ok, false)
        compare(result.error, "compositor backend unavailable")
        compare(wm.lastError, "compositor backend unavailable")
    }

    function test_disconnectClearsWindowModel() {
        wm._applyState(_state())
        fakeBridge.connected = true
        fakeBridge.connected = false

        compare(wm.available, false)
        compare(wm.windows.length, 0)
        compare(wm.lastError, "compositor_unavailable")
    }
}

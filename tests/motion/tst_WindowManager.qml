import QtQuick
import QtTest
import "../../services"

TestCase {
    id: test
    name: "WindowManager"

    WindowManager { id: wm }

    function test_workspaceActivationClearsPreviousOnSameOutput() {
        wm.applyMockSnapshot([], [
            { id: 1, idx: 0, name: "1", output: "DP-1", is_active: true, is_focused: true },
            { id: 2, idx: 1, name: "2", output: "DP-1", is_active: false, is_focused: false },
            { id: 3, idx: 0, name: "1", output: "HDMI-A-1", is_active: true, is_focused: false }
        ], {})

        wm._handleEvent({ WorkspaceActivated: { id: 2, focused: true } })

        const oldWs = wm.workspaces.find(ws => ws.id === 1)
        const newWs = wm.workspaces.find(ws => ws.id === 2)
        const otherOutput = wm.workspaces.find(ws => ws.id === 3)

        compare(oldWs.isActive, false)
        compare(oldWs.isFocused, false)
        compare(newWs.isActive, true)
        compare(newWs.isFocused, true)
        compare(otherOutput.isActive, true)
    }
}

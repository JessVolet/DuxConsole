import QtQuick
import Quickshell.Io
import qs.Modules.Plugins
import "./core/shell"

PluginComponent {
    id: root

    property bool overlayOpen: false
    property string requestedScreen: ""
    property int screenRequestId: 0

    IpcHandler {
        target: "duxConsole"

        function toggle() {
            root.overlayOpen = !root.overlayOpen
        }

        function open() {
            root.overlayOpen = true
        }

        function close() {
            root.overlayOpen = false
        }

        function screen(id: string) {
            const target = String(id ?? "").trim()
            if (target === "")
                return
            root.requestedScreen = target
            root.screenRequestId += 1
            root.overlayOpen = true
        }
    }

    ConsoleOverlay {
        pluginService: root.pluginService
        active: root.overlayOpen
        requestedScreen: root.requestedScreen
        requestedScreenRequest: root.screenRequestId
        onCloseRequested: root.overlayOpen = false
    }
}

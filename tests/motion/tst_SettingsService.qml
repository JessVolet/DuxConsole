pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../core/interaction"
import "../../core/motion"
import "../../core/shell"
import "../../screens/modals"
import "../../services"

TestCase {
    id: test
    name: "SettingsService"
    width: 900
    height: 600
    visible: true
    when: windowShown

    LayerManager { id: layers; navigationManager: nav }
    NavigationManager { id: nav; layerManager: layers; rootContainer: test }

    StyleTokens { id: style }
    MotionTokens { id: motion; animationsEnabled: false }

    QtObject {
        id: mockBridge
        property bool connected: true
        property var sent: []
        signal event(string topic, var data)

        function sendCommand(action, params, callback) {
            sent.push({ action: action, params: params })
            if (action === "config.get" && callback) {
                callback(true, {
                    gamepad: { auto_sleep_minutes: 5, mouse_sensitivity: 15 },
                    capture: { fps: 60, quality: "high", replay_sec: 30 },
                    supervisor: { game_mode_pause: true },
                    restart_required: true,
                    restart_fields: ["capture.codec"]
                }, "")
            } else if (action === "config.set" && callback) {
                callback(true, { ok: true, restart_required: false, restart_fields: [] }, "")
            } else if (action === "gamepad.autosleep.status" && callback) {
                callback(true, { paused: false }, "")
            } else if (action === "gamepad.autosleep.pause" && callback) {
                callback(true, { paused: true }, "")
            } else if (callback) {
                callback(true, {}, "")
            }
        }
    }

    QtObject {
        id: mockController
        property var profiles: ["none", "xbox360", "ps3"]
        property var shortcuts: []
        function listProfiles() {}
        function listShortcuts() {}
        function autosleep(action, cb) {
            mockBridge.sendCommand("gamepad.autosleep." + action, {}, cb)
        }
    }

    Component {
        id: serviceComp
        SettingsService {
            bridge: mockBridge
            controllerService: mockController
            live: true
        }
    }

    Component {
        id: modalHostComp
        Item {
            width: 800
            height: 600
            property alias card1: z1
            property alias card2: z2
            property alias modal: sm
            property string lastEvent: ""

            FocusZone {
                id: z1
                zoneId: "card-1"
                layerManager: layers
                navigationManager: nav
                defaultFocus: true
                width: 100
                height: 100
                x: 20
                y: 20
            }
            FocusZone {
                id: z2
                zoneId: "card-2"
                layerManager: layers
                navigationManager: nav
                width: 100
                height: 100
                x: 160
                y: 20
            }

            SettingsModal {
                id: sm
                sourceItem: z2
                categoryId: "gamepad"
                categoryTitle: "Gamepad"
                layerManager: layers
                navigationManager: nav
                styleTokens: style
                motionTokens: motion
                items: [
                    { id: "prof", rowType: "selector", label: "Profile", valueText: "xbox360", currentValue: "xbox360", options: ["none", "xbox360"] },
                    { id: "sleep", rowType: "stepper", label: "Sleep", value: 10, min: 0, max: 60, step: 5, valueText: "10 min" },
                    { id: "pause", rowType: "toggle", label: "Pause", checked: false }
                ]
                onSelectorStepped: (id, delta) => { lastEvent = "sel:" + id + ":" + delta }
                onStepperChanged: (id, nextVal) => { lastEvent = "step:" + id + ":" + nextVal }
                onToggleFlipped: (id, nextChecked) => { lastEvent = "tog:" + id + ":" + nextChecked }
            }
        }
    }

    function test_loads_and_patches_daemon_config() {
        mockBridge.sent = []
        const service = createTemporaryObject(serviceComp, test)
        verify(service !== null)

        compare(service.daemonConfig.gamepad.auto_sleep_minutes, 5)
        compare(service.daemonConfig.capture.fps, 60)
        compare(service.restartRequired, true)
        compare(service.restartFields.length, 1)

        service.patchDaemonConfig({ capture: { fps: 120 } })
        const patchCall = mockBridge.sent.find(c => c.action === "config.set")
        verify(patchCall !== undefined)
        compare(patchCall.params.config.capture.fps, 120)

        service.toggleAutosleep()
        compare(service.autosleepPaused, true)
    }

    function test_modal_list_diffing_navigation_and_focus_restore() {
        layers.reset()
        const host = createTemporaryObject(modalHostComp, test)
        verify(host !== null)

        nav.ensureFocus("dashboard")
        nav.handleAction("I.Dpad.Right", null)
        compare(layers.activeZone, host.card2)

        layers.push("settings-modal")
        tryVerify(() => layers.activeZone !== null)
        verify(host.modal.isOpen)
        compare(host.modal.currentIndex, 0)

        // Left/Right adjusts active selector without leaving the modal
        nav.handleAction("I.Dpad.Right", null)
        compare(host.lastEvent, "sel:prof:1")

        // Down moves to stepper, Right increments it
        nav.handleAction("I.Dpad.Down", null)
        compare(host.modal.currentIndex, 1)
        nav.handleAction("I.Dpad.Right", null)
        compare(host.lastEvent, "step:sleep:15")

        // Updating items in place preserves currentIndex
        host.modal.items = [
            { id: "prof", rowType: "selector", label: "Profile", valueText: "xbox360", currentValue: "xbox360", options: ["none", "xbox360"] },
            { id: "sleep", rowType: "stepper", label: "Sleep", value: 15, min: 0, max: 60, step: 5, valueText: "15 min" },
            { id: "pause", rowType: "toggle", label: "Pause", checked: false }
        ]
        compare(host.modal.currentIndex, 1)

        // Pop restores focus to card2
        verify(layers.pop())
        nav.ensureFocus("dashboard")
        compare(layers.activeZone, host.card2)
    }
}

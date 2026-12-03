pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../components/widgets"
import "../../core/interaction"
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

    QtObject {
        id: style
        property real skewAngle: -8
        property color accentColor: "#fd9c97"
        property color errorColor: "#B00020"
        property color m3Surface: "#130c0c"
        property color m3SurfaceLow: "#191111"
        property color m3SurfaceContainer: "#201717"
        property color m3SurfaceHigh: "#271d1d"
        property color m3SurfaceHighest: "#2e2323"
        property color m3OnSurface: "#f7e7e6"
        property color m3OnSurfaceVariant: "#b6a8a7"
        property color m3OutlineVariant: "#504645"
        property color m3Primary: "#fd9c97"
        property color m3OnPrimary: "#5f1f1e"
        property color m3SecondaryContainer: "#6b3836"
        property color m3OnSecondaryContainer: "#ffc1bd"
        function m3Alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
        function surfaceColor(role) { return "#201717" }
        function disabledSurfaceColor(role) { return "#191111" }
        function onSurfaceColor(role) { return "#f7e7e6" }
        function disabledOnSurfaceColor(role) { return "#b6a8a7" }
        function borderColor(role) { return "#504645" }
    }

    QtObject {
        id: motion
        property bool animationsEnabled: false
        property int durationFast: 0
        property int durationNormal: 0
        property int durationMorph: 0
        property int fadeInDuration: 0
        property int fadeOutDuration: 0
        property int easingSnappy: Easing.Linear
        property int easingSmooth: Easing.Linear
        property int fadeInEasing: Easing.Linear
        property int fadeOutEasing: Easing.Linear
    }

    Item {
        id: mockBridge
        property bool connected: true
        property var sent: []
        signal event(string topic, var data)

        function sendCommand(action, params, callback) {
            sent.push({ action: action, params: params })
            if (!callback)
                return "req-1"
            if (action === "config.get") {
                callback(true, {
                    gamepad: { auto_sleep_minutes: 5 },
                    capture: { quality: "high", fps: 60, codec: "h264", replay_sec: 30, audio: "default_output" },
                    supervisor: { game_mode_pause: true },
                    discord: { enabled: false }
                }, "")
            } else if (action === "gamepad.autosleep.status") {
                callback(true, { paused: false }, "")
            } else if (action === "gamepad.autosleep.pause") {
                callback(true, { paused: true }, "")
            } else {
                callback(true, {}, "")
            }
            return "req-1"
        }
    }

    ControllerService {
        id: controller
        bridge: mockBridge
    }

    Component {
        id: serviceComp
        SettingsService {
            bridge: mockBridge
            controllerService: controller
            live: true
            doctorChecks: [{ name: "evdev_read", ok: true, detail: "ok" }]
        }
    }

    function test_loads_and_patches_daemon_config() {
        mockBridge.sent = []
        const service = createTemporaryObject(serviceComp, test)
        verify(service !== null)

        compare(service.daemonConfig.gamepad.auto_sleep_minutes, 5)
        compare(service.daemonConfig.capture.fps, 60)

        service.patchDaemonConfig({ capture: { fps: 120 } })
        const patchCall = mockBridge.sent.find(c => c.action === "config.set")
        verify(patchCall !== undefined)
        compare(patchCall.params.capture.fps, 120)

        service.toggleAutosleep()
        compare(service.autosleepPaused, true)
    }

    Component {
        id: catsComp
        SettingsCategoryList {
            width: 300
            height: 500
            layerManager: layers
            navigationManager: nav
            styleTokens: style
            motionTokens: motion
            defaultFocus: true
            categories: [
                { id: "gamepad", label: "Gamepad", icon: "" },
                { id: "captures", label: "Captures", icon: "" }
            ]
        }
    }

    function test_category_and_option_navigation() {
        const cats = createTemporaryObject(catsComp, test)
        verify(cats !== null)

        nav.ensureFocus("dashboard")
        compare(cats.selectedId, "gamepad")
        nav.handleAction("I.Dpad.Down", null)
        compare(cats.selectedId, "captures")
    }
}

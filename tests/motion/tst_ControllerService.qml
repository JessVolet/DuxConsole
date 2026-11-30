import QtQuick
import QtTest
import "../../services"

TestCase {
    id: test
    name: "ControllerService"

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

    ControllerService {
        id: controller
        bridge: fakeBridge
    }

    function init() {
        fakeBridge.connected = false
        fakeBridge.sent = []
        fakeBridge.lastCallback = null
    }

    function test_statusEventFillsPublicState() {
        fakeBridge.event("controller.status", {
            type: "status",
            active: true,
            connected: true,
            grabbed: true,
            device_id: "event9",
            device: "xbox",
            name: "Xbox Wireless Controller",
            profile: "desktop",
            devices: [{ device_id: "event9", connected: true, grabbed: true }]
        })

        compare(controller.active, true)
        compare(controller.grabbed, true)
        compare(controller.deviceId, "event9")
        compare(controller.device, "xbox")
        compare(controller.deviceName, "Xbox Wireless Controller")
        compare(controller.profile, "desktop")
        compare(controller.devices.length, 1)
    }

    function test_telemetryEventDrivesBattery() {
        fakeBridge.event("controller.telemetry", { capacity: 44, status: "Discharging", present: true })

        compare(controller.batteryCapacity, 44)
        compare(controller.batteryStatus, "Discharging")
        compare(controller.batteryPresent, true)
        compare(controller.hasBattery, true)
    }

    function test_missingBatteryIsNotReportedAsZero() {
        fakeBridge.event("controller.telemetry", { capacity: 0, status: "", present: false })

        compare(controller.batteryCapacity, 0)
        compare(controller.hasBattery, false)
    }

    function test_refreshAppliesStatusResponse() {
        fakeBridge.connected = true
        fakeBridge.sent = []
        fakeBridge.lastCallback = null

        controller.refresh()

        compare(fakeBridge.sent[0].action, "status")
        fakeBridge.respond(true, { type: "status", active: true, device: "playstation", profile: "fighting" }, "")

        compare(controller.active, true)
        compare(controller.device, "playstation")
        compare(controller.profile, "fighting")
    }

    function test_setShortcutUsesDaemonFieldNames() {
        controller.setShortcut("BTN_MODE+BTN_TR", "capture.screenshot")

        compare(fakeBridge.sent[0].action, "set_shortcut")
        compare(fakeBridge.sent[0].params.button, "BTN_MODE+BTN_TR")
        compare(fakeBridge.sent[0].params.shortcut_action, "capture.screenshot")
    }

    function test_disconnectClearsControllerAndBattery() {
        fakeBridge.connected = true
        fakeBridge.event("controller.status", { type: "status", active: true, device: "xbox" })
        fakeBridge.event("controller.telemetry", { capacity: 80, status: "Charging", present: true })

        fakeBridge.connected = false

        compare(controller.active, false)
        compare(controller.device, "")
        compare(controller.batteryCapacity, -1)
        compare(controller.hasBattery, false)
    }
}

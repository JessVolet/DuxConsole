import QtQuick

// Public controller state for the UI. dconsole owns the hardware; this service
// only mirrors status/telemetry and forwards explicit user commands.
Item {
    id: service
    visible: false

    signal updated()
    signal telemetryUpdated()

    property var bridge: null
    readonly property bool connected: bridge ? bridge.connected : false

    property bool active: false
    property bool grabbed: false
    readonly property bool padConnected: connected && (deviceId !== "" || devices.some(d => d.connected === true))
    property string deviceId: ""
    property string device: ""
    property string deviceName: ""
    property string devicePath: ""
    property string profile: ""
    property var devices: []
    property var profiles: []
    property var shortcuts: []

    property bool batteryPresent: false
    property int batteryCapacity: -1
    property string batteryStatus: ""
    readonly property bool hasBattery: batteryPresent && batteryCapacity >= 0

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
            if (topic === "controller.status")
                service._applyStatus(data)
            else if (topic === "controller.telemetry")
                service._applyTelemetry(data)
        }
    }

    function _reset() {
        service.active = false
        service.grabbed = false
        service.deviceId = ""
        service.device = ""
        service.deviceName = ""
        service.devicePath = ""
        service.profile = ""
        service.devices = []
        service.batteryPresent = false
        service.batteryCapacity = -1
        service.batteryStatus = ""
        service.lastError = ""
        service.updated()
    }

    function _applyStatus(data) {
        if (!data || typeof data !== "object")
            return
        service.active = data.active === true
        service.grabbed = data.grabbed === true
        service.deviceId = String(data.device_id ?? "")
        service.device = String(data.device ?? "")
        service.deviceName = String(data.name ?? "")
        service.devicePath = String(data.path ?? "")
        service.profile = String(data.profile ?? "")
        service.devices = Array.isArray(data.devices) ? data.devices : []
        service.lastError = data.error ? String(data.error) : ""
        service.updated()
    }

    function _applyTelemetry(data) {
        if (!data || typeof data !== "object")
            return
        const capacity = Number(data.capacity)
        service.batteryCapacity = Number.isFinite(capacity) ? capacity : -1
        service.batteryStatus = String(data.status ?? "")
        service.batteryPresent = data.present === true
        service.telemetryUpdated()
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

    function refresh(callback) {
        service._command("status", {}, (ok, data, error) => {
            if (ok)
                service._applyStatus(data)
            if (callback)
                callback(ok, data, error)
        })
    }

    function listProfiles(callback) {
        service._command("list_profiles", {}, (ok, data, error) => {
            if (ok)
                service.profiles = Array.isArray(data?.profiles) ? data.profiles : []
            if (callback)
                callback(ok, data, error)
        })
    }

    function selectDevice(id, callback) {
        service._command("select_device", { device_id: String(id ?? "") }, callback)
    }

    function setProfile(name, callback) {
        service._command("set_profile", { profile: String(name ?? "") }, callback)
    }

    function listShortcuts(callback) {
        service._command("list_shortcuts", {}, (ok, data, error) => {
            if (ok)
                service.shortcuts = Array.isArray(data?.shortcuts) ? data.shortcuts : []
            if (callback)
                callback(ok, data, error)
        })
    }

    function setShortcut(button, action, callback) {
        service._command("set_shortcut", { button: String(button ?? ""), shortcut_action: String(action ?? "") }, callback)
    }

    function rumble(options, callback) {
        const params = {}
        if (options?.strong !== undefined)
            params.strong = options.strong
        if (options?.weak !== undefined)
            params.weak = options.weak
        if (options?.durationMs !== undefined)
            params.duration_ms = options.durationMs
        if (options?.deviceId)
            params.device_id = String(options.deviceId)
        service._command("rumble", params, callback)
    }

    function powerOff(callback) {
        service._command("power_off", {}, callback)
    }

    function release(callback) {
        service._command("release", {}, callback)
    }

    function setLed(code, on, callback) {
        service._command("set_led", { led_code: Number(code), led_on: on === true }, callback)
    }

    function getRemap(deviceId, callback) {
        service._command("get_device_remap", { device_id: String(deviceId ?? "") }, callback)
    }

    function setRemap(deviceId, buttons, axes, callback) {
        service._command("set_device_remap", {
            device_id: String(deviceId ?? ""),
            buttons: buttons ?? [],
            axes: axes ?? []
        }, callback)
    }

    function previewRemap(deviceId, buttons, axes, callback) {
        service._command("preview_device_remap", {
            device_id: String(deviceId ?? ""),
            buttons: buttons ?? [],
            axes: axes ?? []
        }, callback)
    }

    function cancelRemap(deviceId, callback) {
        service._command("cancel_device_remap", { device_id: String(deviceId ?? "") }, callback)
    }

    function autosleep(action, callback) {
        service._command("gamepad.autosleep." + String(action ?? "status"), {}, callback)
    }
}

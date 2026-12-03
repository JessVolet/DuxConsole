import QtQuick
import Quickshell.Io

// Settings model for the Settings screen. Bridges uiconfig.json (live UI
// reload), dconsole config.get/config.set, ControllerService, CaptureService
// and `dconsole doctor --json`.
Item {
    id: service
    visible: false

    property var bridge: null
    property var controllerService: null
    property var captureService: null
    property bool live: false

    readonly property bool connected: bridge ? bridge.connected : false
    property var daemonConfig: ({})
    property var uiConfig: ({})
    property var doctorChecks: []
    property bool doctorRunning: false
    property bool autosleepPaused: false
    property bool restartRequired: false
    property var restartFields: []
    property string lastError: ""

    property int _configSeq: 0
    property string _doctorBuffer: ""
    property var _pendingPatch: null

    onLiveChanged: {
        if (live) {
            uiConfigFile.reload()
            if (connected)
                refresh()
        }
    }

    onConnectedChanged: {
        if (connected && live)
            refresh()
    }

    FileView {
        id: uiConfigFile
        path: Qt.resolvedUrl("../uiconfig.json").toString().replace("file://", "")
        watchChanges: true
        onLoaded: service._parseUiConfig(text())
        onFileChanged: reload()
    }

    Timer {
        id: patchDebounceTimer
        interval: 250
        repeat: false
        onTriggered: {
            const merged = service._pendingPatch
            service._pendingPatch = null
            if (merged)
                service.patchDaemonConfig(merged)
        }
    }

    Process {
        id: doctorProcess
        command: ["dconsole", "doctor", "--json"]
        stdout: SplitParser {
            onRead: line => { service._doctorBuffer += line + "\n" }
        }
    }

    Connections {
        target: doctorProcess
        ignoreUnknownSignals: true

        function onExited(code, status) {
            service.doctorRunning = false
            const raw = service._doctorBuffer.trim()
            service._doctorBuffer = ""
            if (raw === "")
                return
            try {
                const parsed = JSON.parse(raw)
                if (Array.isArray(parsed))
                    service.doctorChecks = parsed
            } catch (_) {
                service.lastError = "doctor_parse_failed"
            }
        }
    }

    function _parseUiConfig(raw) {
        try {
            const parsed = JSON.parse(raw)
            if (parsed && typeof parsed === "object")
                service.uiConfig = parsed
        } catch (_) {
        }
    }

    function updateUiConfig(mutator) {
        if (typeof mutator !== "function")
            return false
        const next = JSON.parse(JSON.stringify(service.uiConfig || {}))
        mutator(next)
        service.uiConfig = next
        uiConfigFile.setText(JSON.stringify(next, null, 2) + "\n")
        return true
    }

    function _mergeObjects(target, source) {
        const out = Object.assign({}, target || {})
        for (const k in source) {
            const v = source[k]
            if (v && typeof v === "object" && !Array.isArray(v) && out[k] && typeof out[k] === "object" && !Array.isArray(out[k]))
                out[k] = _mergeObjects(out[k], v)
            else
                out[k] = v
        }
        return out
    }

    function _applyRestartMeta(data) {
        if (!data || typeof data !== "object")
            return
        if (data.restart_required !== undefined)
            service.restartRequired = Boolean(data.restart_required)
        if (Array.isArray(data.restart_fields))
            service.restartFields = data.restart_fields
    }

    function refresh() {
        if (!connected)
            return
        const seq = ++service._configSeq
        bridge.sendCommand("config.get", null, (ok, data, error) => {
            if (seq !== service._configSeq)
                return
            if (!ok) {
                service.lastError = error || "config_unavailable"
                return
            }
            service.lastError = ""
            if (data && typeof data === "object") {
                service.daemonConfig = data
                service._applyRestartMeta(data)
            }
        })
        if (controllerService) {
            controllerService.listProfiles()
            controllerService.listShortcuts()
            controllerService.autosleep("status", (ok, data) => {
                if (ok && data && typeof data === "object")
                    service.autosleepPaused = data.paused === true
            })
        }
        if (doctorChecks.length === 0)
            runDoctor()
    }

    function patchDaemonConfig(patch) {
        if (!patch || typeof patch !== "object")
            return
        service.daemonConfig = _mergeObjects(service.daemonConfig, patch)
        if (!connected)
            return
        bridge.sendCommand("config.set", { config: patch }, (ok, data, error) => {
            if (!ok) {
                service.lastError = error || "config_save_failed"
                return
            }
            service.lastError = ""
            service._applyRestartMeta(data)
            service.refresh()
        })
    }

    function patchDaemonConfigDebounced(patch) {
        if (!patch || typeof patch !== "object")
            return
        service.daemonConfig = _mergeObjects(service.daemonConfig, patch)
        service._pendingPatch = _mergeObjects(service._pendingPatch, patch)
        patchDebounceTimer.restart()
    }

    function toggleAutosleep() {
        if (!controllerService)
            return
        const action = autosleepPaused ? "resume" : "pause"
        controllerService.autosleep(action, (ok, data) => {
            if (ok && data && typeof data === "object")
                service.autosleepPaused = data.paused === true
            else if (ok)
                service.autosleepPaused = !service.autosleepPaused
        })
    }

    function runDoctor() {
        if (doctorRunning)
            return
        _doctorBuffer = ""
        doctorRunning = true
        doctorProcess.running = true
    }
}

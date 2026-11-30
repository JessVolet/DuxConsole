import QtQuick
import Quickshell.Io

Item {
    id: input
    visible: false

    // Señal única que consume toda la UI
    signal triggered(string action, var payload)
    signal analogReset()

    // Para glifos adaptativos: "keyboard" | "xbox" | "playstation"
    property string activeDevice: "keyboard"
    property string lastAction: ""
    property var config: ({})
    // dconsole owns the active pad; keyboard input still wins while typing.
    property var controllerService: null

    readonly property string controllerDevice: controllerService ? controllerService.device : ""

    onControllerDeviceChanged: {
        if (controllerDevice !== "")
            activeDevice = controllerDevice
        else if (activeDevice !== "keyboard")
            activeDevice = "keyboard"
    }

    // Estado interno de gestos y repetición
    property bool _guideHeld: false
    property bool _chordConsumed: false
    property string _heldRepeatable: ""
    property string _repeatKey: ""
    property string _guideKey: ""
    property var _heldByKey: ({})

    FileView {
        id: configFile
        path: Qt.resolvedUrl("../../inputconfig.json").toString().replace("file://", "")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                input.config = JSON.parse(text())
                input.resetState()
                input._validateKeyboardMap()
            } catch (e) {
                console.warn("DuxConsole [InputManager]: Error en inputconfig.json ->", e)
            }
        }
    }

    // Hold de Guide (0.3s)
    Timer {
        id: guideHoldTimer
        interval: input.config?.gestures?.holds?.["I.Guide"]?.ms ?? 300
        repeat: false
        onTriggered: {
            if (input._guideHeld && !input._chordConsumed) {
                input._chordConsumed = true
                const emitAction = input.config?.gestures?.holds?.["I.Guide"]?.emit ?? "I.Guide.Hold"
                input._emit(emitAction, null)
            }
        }
    }

    // Repeater (retardo inicial -> tick constante)
    Timer {
        id: repeatDelayTimer
        interval: input.config?.gestures?.repeatInitialMs ?? 330
        repeat: false
        onTriggered: {
            if (input._heldRepeatable !== "") {
                input._emit(input._heldRepeatable, { repeat: true })
                repeatTickTimer.start()
            }
        }
    }

    Timer {
        id: repeatTickTimer
        interval: input.config?.gestures?.repeatIntervalMs ?? 110
        repeat: true
        onTriggered: {
            if (input._heldRepeatable !== "")
                input._emit(input._heldRepeatable, { repeat: true })
            else
                stop()
        }
    }

    function _emit(action, payload) {
        lastAction = action
        triggered(action, payload)
    }

    function _stopRepeat() {
        _heldRepeatable = ""
        _repeatKey = ""
        repeatDelayTimer.stop()
        repeatTickTimer.stop()
    }

    function _isRepeatable(action) {
        const list = config?.gestures?.repeatable ?? []
        return list.indexOf(action) !== -1
    }

    function _keyId(source, code) {
        return source + ":" + code
    }

    readonly property var _supportedKeyNames: {
        const names = ["Return", "Escape", "Tab", "Space", "Up", "Down", "Left", "Right"]
        for (let c = Qt.Key_A; c <= Qt.Key_Z; ++c)
            names.push(String.fromCharCode(c))
        for (let c = Qt.Key_0; c <= Qt.Key_9; ++c)
            names.push(String.fromCharCode(c))
        for (let i = 1; i <= 12; ++i)
            names.push("F" + i)
        return names
    }

    function _validateKeyboardMap() {
        const keyboard = config?.keyboard ?? ({})
        for (const name of Object.keys(keyboard)) {
            if (_supportedKeyNames.indexOf(name) === -1)
                console.warn("DuxConsole [InputManager]: unsupported keyboard key", name)
        }
    }

    // --- Puerta de entrada unificada (Teclado hoy / dconsole mañana) ---

    function handleRawPress(source, code, deviceLabel) {
        activeDevice = deviceLabel ?? (source === "keyboard" ? "keyboard" : "xbox")

        const semantic = config?.[source]?.[code]
        if (!semantic) return

        const keyId = _keyId(source, code)
        _heldByKey[keyId] = semantic

        if (semantic === "I.Guide") {
            _guideHeld = true
            _guideKey = keyId
            _chordConsumed = false
            guideHoldTimer.restart()
            return
        }

        // Acorde Guide + acción (ej. Guide + RB)
        if (_guideHeld) {
            const chordAction = config?.gestures?.chords?.["I.Guide+" + semantic]
            if (chordAction) {
                _chordConsumed = true
                guideHoldTimer.stop()
                _emit(chordAction, null)
                return
            }
        }

        _emit(semantic, { repeat: false })

        if (_isRepeatable(semantic)) {
            _heldRepeatable = semantic
            _repeatKey = keyId
            repeatTickTimer.stop()
            repeatDelayTimer.restart()
        }
    }

    function handleRawRelease(source, code) {
        const keyId = _keyId(source, code)
        const semantic = _heldByKey[keyId]
        delete _heldByKey[keyId]
        if (!semantic) return

        if (semantic === "I.Guide") {
            if (keyId !== _guideKey)
                return
            guideHoldTimer.stop()
            if (_guideHeld && !_chordConsumed)
                _emit("I.Guide", null)
            _guideHeld = false
            _guideKey = ""
            _chordConsumed = false
            return
        }

        if (keyId === _repeatKey)
            _stopRepeat()
    }

    // Para ejes analógicos (Stick R) cuando conectemos dconsole
    function handleAnalog(axisAction, x, y, deviceLabel) {
        if (!Number.isFinite(x) || !Number.isFinite(y) || Math.abs(x) > 1 || Math.abs(y) > 1) return
        activeDevice = deviceLabel ?? "xbox"
        _emit(axisAction, { x: x, y: y })
    }

    function resetState() {
        analogReset()
        _guideHeld = false
        _chordConsumed = false
        _guideKey = ""
        _heldByKey = ({})
        guideHoldTimer.stop()
        _stopRepeat()
    }

    // --- Adaptador de teclado Qt ---

    function processKeyEvent(event, isPress) {
        if (event.isAutoRepeat) {
            event.accepted = true
            return
        }
        const keyName = _qtKeyToName(event)
        if (!keyName) return

        if (isPress) handleRawPress("keyboard", keyName, "keyboard")
        else handleRawRelease("keyboard", keyName)
        event.accepted = true
    }

    function _qtKeyToName(event) {
        const key = event.key
        if (key >= Qt.Key_A && key <= Qt.Key_Z)
            return String.fromCharCode(key)
        if (key >= Qt.Key_0 && key <= Qt.Key_9)
            return String.fromCharCode(key)
        if (key >= Qt.Key_F1 && key <= Qt.Key_F12)
            return "F" + (key - Qt.Key_F1 + 1)
        const map = {
            [Qt.Key_Return]: "Return", [Qt.Key_Enter]: "Return",
            [Qt.Key_Escape]: "Escape", [Qt.Key_Tab]: "Tab", [Qt.Key_Space]: "Space",
            [Qt.Key_Up]: "Up", [Qt.Key_Down]: "Down", [Qt.Key_Left]: "Left", [Qt.Key_Right]: "Right"
        }
        return map[key] ?? ""
    }
}

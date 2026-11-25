pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../core/shell"

TestCase {
    id: test
    name: "InputManager"
    width: 200
    height: 100
    visible: true
    when: windowShown

    InputManager { id: input }

    SignalSpy {
        id: triggeredSpy
        target: input
        signalName: "triggered"
    }

    function init() {
        input.resetState()
        input.config = ({ keyboard: {}, gestures: {} })
        triggeredSpy.clear()
    }

    function test_releaseUsesPressMapping() {
        input.config = ({
            keyboard: { Down: "I.Dpad.Down" },
            gestures: { repeatable: ["I.Dpad.Down"], holds: {} }
        })
        input.handleRawPress("keyboard", "Down", "keyboard")
        compare(input._heldRepeatable, "I.Dpad.Down")

        input.config = ({
            keyboard: { Down: "I.Accept" },
            gestures: { repeatable: ["I.Dpad.Down"], holds: {} }
        })
        input.handleRawRelease("keyboard", "Down")
        compare(input._heldRepeatable, "")
        compare(input._repeatKey, "")
    }

    function test_removedMappingDoesNotKeepRepeat() {
        input.config = ({
            keyboard: { Down: "I.Dpad.Down" },
            gestures: { repeatable: ["I.Dpad.Down"], holds: {} }
        })
        input.handleRawPress("keyboard", "Down", "keyboard")
        input.config = ({ keyboard: {}, gestures: { repeatable: ["I.Dpad.Down"], holds: {} } })
        input.handleRawRelease("keyboard", "Down")
        compare(input._heldRepeatable, "")
        compare(input._repeatKey, "")
    }

    function test_printableKeyMapping() {
        input.config = ({ keyboard: { A: "I.Accept" }, gestures: {} })
        input.processKeyEvent({ key: Qt.Key_A, isAutoRepeat: false, accepted: false }, true)
        compare(triggeredSpy.count, 1)
        compare(triggeredSpy.signalArguments[0][0], "I.Accept")
        input.processKeyEvent({ key: Qt.Key_A, isAutoRepeat: false, accepted: false }, false)
    }
}

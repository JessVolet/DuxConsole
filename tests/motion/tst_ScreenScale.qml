pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../core/shell"

TestCase {
    id: test
    name: "ScreenScale"
    width: 1280
    height: 720
    visible: true
    when: windowShown

    QtObject {
        id: style
        property real uiScale: 1.0
    }

    ScreenBase {
        id: base
        anchors.fill: parent
        styleTokens: style

        Item {
            id: content
            anchors.fill: parent
        }
    }

    function test_contentScalesToDesign() {
        tryVerify(() => Math.abs(base.contentScale - 0.8) < 0.001)
        verify(content.width > base.width)
        verify(content.height > base.height)
    }

    function test_userScaleMultiplies() {
        style.uiScale = 1.1
        tryVerify(() => Math.abs(base.contentScale - 0.88) < 0.001)
        style.uiScale = 1.0
    }
}

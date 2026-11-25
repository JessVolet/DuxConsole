pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../core/shell"

TestCase {
    id: test
    name: "SlideManager"
    width: 400
    height: 300
    visible: true
    when: windowShown

    QtObject {
        id: registry
        property var screens: [
            { id: "home", source: Qt.resolvedUrl("../support/SlideStub.qml") },
            { id: "sound", source: Qt.resolvedUrl("../support/SlideStub.qml"), aliases: ["audio"] },
            { id: "lab", source: Qt.resolvedUrl("../support/SlideStub.qml"), hidden: true, aliases: ["test"] }
        ]
        property var visibleScreens: screens.filter(entry => !entry.hidden)
    }

    QtObject { id: input }

    SlideManager {
        id: manager
        anchors.fill: parent
        registry: registry
        inputManager: input
        overlayActive: true
    }

    function init() {
        manager.overlayActive = true
        manager.select("home")
        tryVerify(() => manager.activeScreen !== null)
    }

    function test_openingPlaysEntranceSlide() {
        manager.overlayActive = false
        const token = manager._entranceToken
        manager.overlayActive = true
        tryVerify(() => manager._entranceToken === token + 1)
        tryVerify(() => manager.currentLoader.slideX > 0)
    }

    function test_slideDirectionFollowsNavigation() {
        manager.next()
        compare(manager._slideDirection, 1)
        verify(manager.currentLoader.slideX > 0)
        manager.prev()
        compare(manager._slideDirection, -1)
        verify(manager.currentLoader.slideX < 0)
    }

    function test_navigationSkipsHiddenScreens() {
        tryVerify(() => manager.activeScreen !== null)
        manager.next()
        compare(manager.currentIndex, 1)
        manager.next()
        compare(manager.currentIndex, 0)
        manager.prev()
        compare(manager.currentIndex, 1)
    }

    function test_visitedScreensStayLoaded() {
        manager.select("home")
        tryVerify(() => manager.activeScreen !== null)
        const home = manager.activeScreen

        manager.select("sound")
        tryVerify(() => manager.activeScreen !== null && manager.activeScreen !== home)
        const sound = manager.activeScreen

        manager.select("home")
        compare(manager.activeScreen, home)
        compare(home.visible, true)
        compare(sound.visible, false)
    }

    function test_hiddenScreenOnlyBySelection() {
        manager.select("test")
        compare(manager.currentIndex, 2)
        compare(manager.currentVisibleIndex, -1)
        tryVerify(() => manager.activeScreen !== null)

        manager.next()
        compare(manager.currentIndex, 0)
    }

    function test_currentScreenSurvivesClose() {
        manager.select("home")
        tryVerify(() => manager.activeScreen !== null)
        const home = manager.activeScreen

        manager.overlayActive = false
        tryVerify(() => manager.activeScreen === home && manager.activeScreen.screenActive === false)

        manager.overlayActive = true
        tryVerify(() => manager.activeScreen === home && manager.activeScreen.screenActive === true)
    }

    function test_nonCurrentUnloadsOnClose() {
        manager.select("home")
        tryVerify(() => manager.activeScreen !== null)

        manager.select("sound")
        tryVerify(() => manager.activeScreen !== null)
        const sound = manager.activeScreen

        manager.overlayActive = false
        tryVerify(() => manager.activeScreen === sound)

        manager.select("home")
        compare(manager.currentIndex, 0)
        tryVerify(() => manager.activeScreen !== null && manager.activeScreen !== sound)
    }
}

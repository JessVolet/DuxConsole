pragma ComponentBehavior: Bound
import QtQuick
import QtTest
import "../../core/interaction"

TestCase {
    id: test
    name: "NavigationVisibility"
    width: 400
    height: 300
    visible: true
    when: windowShown

    LayerManager { id: layers; navigationManager: nav }
    NavigationManager { id: nav; layerManager: layers; rootContainer: test }

    Item {
        id: hiddenParent
        anchors.fill: parent
        visible: false

        FocusZone {
            id: hiddenZone
            x: 0
            y: 0
            width: 10
            height: 10
            layerManager: layers
            navigationManager: nav
        }
    }

    FocusZone {
        id: visibleZone
        x: 100
        y: 100
        width: 10
        height: 10
        layerManager: layers
        navigationManager: nav
    }

    function init() {
        hiddenParent.visible = false
        layers.reset()
        layers.setActiveZone(null)
    }

    function test_hiddenAncestorIsNotFocusable() {
        compare(nav.zones.length, 2)
        verify(!nav.isFocusable(hiddenZone))
        verify(nav.isFocusable(visibleZone))
        verify(!layers.focusZone(hiddenZone))
        compare(layers.activeZone, null)
    }

    function test_ensureFocusSkipsHiddenAncestor() {
        verify(nav.ensureFocus("dashboard"))
        compare(layers.activeZone, visibleZone)
    }

    function test_revealingAncestorMakesZoneFocusable() {
        hiddenParent.visible = true
        verify(nav.isFocusable(hiddenZone))
        verify(layers.focusZone(hiddenZone))
        compare(layers.activeZone, hiddenZone)
    }
}
